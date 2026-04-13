public class OzonetelHTRQueue implements Queueable, Database.AllowsCallouts {

    private List<Id> tdIds;

    public OzonetelHTRQueue(List<Test_Drive__c> tdList){
        tdIds = new List<Id>();
        for(Test_Drive__c td : tdList){
            tdIds.add(td.Id);
        }
    }

    public OzonetelHTRQueue(List<Id> tdIds){
        this.tdIds = tdIds;
    }

    public void execute(QueueableContext qc){
        try{
            if(tdIds == null || tdIds.isEmpty()) return;

            Id currentId = tdIds.remove(0);

            Test_Drive__c td = [
                SELECT Id, Test_Ride_Date__c,
                       Lead__r.Phone,
                       Opportunity__r.Phone__c,
                       Opportunity__r.Account.Phone
                FROM Test_Drive__c
                WHERE Id = :currentId
                LIMIT 1
            ];

            String phone = getPhone(td);

            if(String.isNotBlank(phone)){
                sendWhatsApp(phone, td, 'home_test_ride_is_scheduled');
                sendWhatsApp(phone, td, 'htr_confirmation');
            }

            enqueueNext();

        }catch(Exception e){
            System.debug('Queue Error => ' + e.getMessage());
        }
    }

    private void enqueueNext(){
        if(!tdIds.isEmpty()){
            System.enqueueJob(new OzonetelHTRQueue(tdIds));
        }
    }

    private String getPhone(Test_Drive__c td){
        if(td.Lead__r != null && td.Lead__r.Phone != null){
            return '91' + td.Lead__r.Phone;
        }
        if(td.Opportunity__r != null && td.Opportunity__r.Phone__c != null){
            return '91' + td.Opportunity__r.Phone__c;
        }
        if(td.Opportunity__r != null && td.Opportunity__r.Account != null 
           && td.Opportunity__r.Account.Phone != null){
            return '91' + td.Opportunity__r.Account.Phone;
        }
        return null;
    }

    private void sendWhatsApp(String phone, Test_Drive__c td, String recordName){
        try{
            Ozontel_Whatsaap_Msg__c config =
                Ozontel_Whatsaap_Msg__c.getInstance(recordName);

            if(config == null) return;

            HttpRequest req = new HttpRequest();
            req.setEndpoint(config.End_point__c);
            req.setMethod('POST');
            req.setHeader('apikey', config.Api_Key__c);
            req.setHeader('Content-Type', 'application/json');

            String formattedDate = td.Test_Ride_Date__c != null 
                ? td.Test_Ride_Date__c.format('dd-MM-yyyy') 
                : '';

            Map<String, Object> bodyMap = new Map<String, Object>{
                'recipient' => new Map<String, Object>{
                    'id' => phone
                },
                'kookoo_id' => 'OZNTLWA:918197205802',
                'type' => 'template',
                'template' => new Map<String, Object>{
                    'name' => config.Template_Name__c,
                    'language' => 'en_US',
                    'parameters' => new Map<String, Object>{
                        '1' => formattedDate
                    }
                }
            };

            req.setBody(JSON.serialize(bodyMap));

            Http http = new Http();
            HttpResponse res = http.send(req);

            handleResponse(req, res, phone);

        }catch(Exception e){
            System.debug(recordName + ' Error => ' + e.getMessage());
        }
    }

    private void handleResponse(HttpRequest req, HttpResponse res, String phone){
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
                
                if(status != null && status.toLowerCase() == 'success'){
                    System.debug('Message ===> ' + message);
                    insertLog(req, res, 'Success', phone);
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
            
            String responseBody = res != null ? res.getBody() : null;
            logObj.Response_Payload__c = 'Phone: ' + phone + ' | Response: ' + responseBody;
            
            logObj.Status__c = status;
            insert logObj;
        }catch(Exception e){
            System.debug('Log Insert Error => ' + e.getMessage());
        }
    }
}