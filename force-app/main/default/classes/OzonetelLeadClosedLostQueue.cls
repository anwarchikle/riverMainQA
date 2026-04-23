public class OzonetelLeadClosedLostQueue implements Queueable, Database.AllowsCallouts {

    private List<Id> leadIds;

    public OzonetelLeadClosedLostQueue(List<Lead> leads){
        leadIds = new List<Id>();
        for(Lead l : leads){
            leadIds.add(l.Id);
        }
    }

    public OzonetelLeadClosedLostQueue(List<Id> leadIds){
        this.leadIds = leadIds;
    }

    public void execute(QueueableContext qc){
        try{
            if(leadIds == null || leadIds.isEmpty()) return;

            Id currentId = leadIds.remove(0);

            Lead l = [
                SELECT Id, Phone
                FROM Lead
                WHERE Id = :currentId
                LIMIT 1
            ];

            if(String.isNotBlank(l.Phone)){
                sendWhatsApp(l);
            }

            enqueueNext();

        }catch(Exception e){
            System.debug('Queue Error => ' + e.getMessage());
        }
    }

    private void enqueueNext(){
        if(!leadIds.isEmpty()){
            System.enqueueJob(new OzonetelLeadClosedLostQueue(leadIds));
        }
    }

    private void sendWhatsApp(Lead l){
        try{
            Ozontel_Whatsaap_Msg__c config = 
                Ozontel_Whatsaap_Msg__c.getInstance('cx_not_interested');

            if(config == null) return;

            HttpRequest req = new HttpRequest();
            req.setEndpoint(config.End_Point__c);
            req.setMethod('POST');
            req.setHeader('apikey', config.Api_Key__c);
            req.setHeader('Content-Type', 'application/json');

            String finalPhone = '91' + l.Phone;

            Map<String, Object> bodyMap = new Map<String, Object>{
                'recipient' => new Map<String, Object>{
                    'id' => finalPhone
                },
                'kookoo_id' => 'OZNTLWA:918197205802',
                'type' => 'template',
                'template' => new Map<String, Object>{
                    'name' => config.Template_Name__c,
                    'language' => 'en_US',
                    'parameters' => new Map<String, Object>()
                }
            };

            req.setBody(JSON.serialize(bodyMap));

            Http http = new Http();
            HttpResponse res = http.send(req);

            handleResponse(req, res, l, config);

        }catch(Exception e){
            System.debug('Callout Error => ' + e.getMessage());
        }
    }

    private void handleResponse(HttpRequest req, HttpResponse res, Lead l, Ozontel_Whatsaap_Msg__c config){
        System.debug('Response Body ===> ' + (res != null ? res.getBody() : null));
        
        if(res == null){
            insertLog(req, null, 'Failed', l.Phone);
            return;
        }
        
        Integer statusCode = res.getStatusCode();
        
        if(statusCode == 200 || statusCode == 201){
            
            Map<String,Object> responseMap = 
                (Map<String,Object>) JSON.deserializeUntyped(res.getBody());
            
            if(responseMap != null && responseMap.containsKey('status')){
                
                String status = String.valueOf(responseMap.get('status'));
                String message = String.valueOf(responseMap.get('message'));
                String msgId = responseMap.containsKey('message_id') 
                                ? String.valueOf(responseMap.get('message_id')) 
                                : null;
                
                if(status != null && status.toLowerCase() == 'success'){
                    insertLog(req, res, 'Success', l.Phone);

                    createMessageManagerRecord(
                        l.Id,
                        msgId,
                        config.Template_Name__c,
                        message
                    );

                }else{
                    insertLog(req, res, 'Failed', l.Phone);
                }
            }else{
                insertLog(req, res, 'Failed', l.Phone);
            }
            
        }else{
            insertLog(req, res, 'Failed', l.Phone);
        }
    }
    
    private void insertLog(HttpRequest req, HttpResponse res, String status, String phone){
        try{
            Integration_log__c logObj = new Integration_log__c();
            logObj.Integration_Type__c = 'IVR WhatsApp';
            logObj.Request_Payload__c = req != null ? req.getBody() : null;
            logObj.Response_Payload__c = res != null ? res.getBody() : null;
            logObj.Phone__c = phone;
            logObj.Status__c = status;
            insert logObj;
        }catch(Exception e){
            System.debug('Log Insert Error => ' + e.getMessage());
        }
    }

    public static void createMessageManagerRecord(Id leadId,String message_id,String template_name,String message_status){
        try{
            Message_Manager__c m = new Message_Manager__c();
            m.Lead__c = leadId;
            m.Message_Id__c = message_id;
            m.Template_Name__c = template_name;
            m.Message_Status__c = message_status;
            m.Sent_Date_Time__c = System.now();
            m.Message_Type__c = 'WhatsApp';
            insert m;
        }catch(Exception e){
            System.debug('Error Occurred ===> '+e.getMessage() + ' at Line Number ===>'+e.getLineNumber());
        }
    }
}