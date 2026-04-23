public class OzonetelMessageOnFollowUp_CNC implements Queueable, Database.AllowsCallouts {

    private List<Id> followUpIds;

    public OzonetelMessageOnFollowUp_CNC(List<Follow_Up__c> fuList){
        followUpIds = new List<Id>();
        for(Follow_Up__c fu : fuList){
            followUpIds.add(fu.Id);
        }
    }

    public OzonetelMessageOnFollowUp_CNC(List<Id> followUpIds){
        this.followUpIds = followUpIds;
    }

    public void execute(QueueableContext qc){
        try{
            if(followUpIds == null || followUpIds.isEmpty()) return;

            Id currentId = followUpIds.remove(0);

            Follow_Up__c fu = [
                SELECT Id,
                       Lead__c,
                       Lead__r.Phone,
                       Opportunity__r.Phone__c,
                       Opportunity__r.Account.Phone
                FROM Follow_Up__c
                WHERE Id = :currentId
                LIMIT 1
            ];

            String phone = getPhone(fu);

            if(String.isNotBlank(phone)){
                sendWhatsApp(fu, phone);
            }

            enqueueNext();

        }catch(Exception e){
            System.debug('Queue Error => ' + e.getMessage());
        }
    }

    private void enqueueNext(){
        if(!followUpIds.isEmpty()){
            System.enqueueJob(new OzonetelMessageOnFollowUp_CNC(followUpIds));
        }
    }

    private String getPhone(Follow_Up__c fu){
        if(fu.Lead__r != null && fu.Lead__r.Phone != null){
            return '91' + fu.Lead__r.Phone;
        }
        if(fu.Opportunity__r != null && fu.Opportunity__r.Phone__c != null){
            return '91' + fu.Opportunity__r.Phone__c;
        }
        if(fu.Opportunity__r != null && fu.Opportunity__r.Account != null 
           && fu.Opportunity__r.Account.Phone != null){
            return '91' + fu.Opportunity__r.Account.Phone;
        }
        return null;
    }

    private void sendWhatsApp(Follow_Up__c fu, String phone){
        try{
            Ozontel_Whatsaap_Msg__c config =
                Ozontel_Whatsaap_Msg__c.getInstance('unable_to_connect_call_message_');

            if(config == null) return;

            HttpRequest req = new HttpRequest();
            req.setEndpoint(config.End_Point__c); // FIXED field name
            req.setMethod('POST');
            req.setHeader('apikey', config.Api_Key__c);
            req.setHeader('Content-Type', 'application/json');

            Map<String, Object> bodyMap = new Map<String, Object>{
                'recipient' => new Map<String, Object>{
                    'id' => phone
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

            handleResponse(req, res, fu, config, phone);

        }catch(Exception e){
            System.debug('CNC Callout Error => ' + e.getMessage());
        }
    }

    private void handleResponse(HttpRequest req, HttpResponse res, Follow_Up__c fu, Ozontel_Whatsaap_Msg__c config, String phone){
        System.debug('Response Body ===> ' + (res != null ? res.getBody() : null));
        
        if(res == null){
            insertLog(req, null, 'Failed', phone);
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
                    insertLog(req, res, 'Success', phone);

                    if(fu.Lead__c != null){
                        createMessageManagerRecord(
                            fu.Lead__c,
                            msgId,
                            config.Template_Name__c,
                            message
                        );
                    }

                }else{
                    insertLog(req, res, 'Failed', phone);
                }
            }else{
                insertLog(req, res, 'Failed', phone);
            }
            
        }else{
            insertLog(req, res, 'Failed', phone);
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