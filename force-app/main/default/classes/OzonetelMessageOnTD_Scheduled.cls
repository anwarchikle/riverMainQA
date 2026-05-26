public class OzonetelMessageOnTD_Scheduled implements Queueable, Database.AllowsCallouts {
    
    private List<Id> tdIds;
    
    public OzonetelMessageOnTD_Scheduled(List<Test_Drive__c> tdList){
        tdIds = new List<Id>();
        for(Test_Drive__c td : tdList){
            tdIds.add(td.Id);
        }
    }
    
    public OzonetelMessageOnTD_Scheduled(List<Id> tdIds){
        this.tdIds = tdIds;
    }
    
    public void execute(QueueableContext qc){
        try{
            if(tdIds == null || tdIds.isEmpty()) return;
            
            Id currentTdId = tdIds.remove(0);
            
            Test_Drive__c td = [
                SELECT Id, Test_Ride_Date__c, 
                       Lead__r.Phone, Lead__r.PostalCode,
                       Opportunity__r.Phone__c, 
                       Opportunity__r.Account.Phone,Lead__c
                FROM Test_Drive__c 
                WHERE Id = :currentTdId LIMIT 1
            ];
            
            if(td.Lead__r.PostalCode == null){
                enqueueNext();
                return;
            }
            
            Pin_Code__c pinCode = [
                SELECT Id, Store_Location__c, 
                       Dealer_Service_Center__r.Store_Name__c 
                FROM Pin_Code__c 
                WHERE Area_Pincode__c = :td.Lead__r.PostalCode 
                LIMIT 1
            ];
            
            String phone = getPhone(td);
            
            if(String.isNotBlank(phone) && pinCode.Store_Location__c != null){
                sendWhatsApp(td, pinCode, phone);

                SendSMS.sendSMS(phone,'Test Ride Created',td.Test_Ride_Date__c,pinCode.Store_Location__c,'');
            }
            
            enqueueNext();
            
        }catch(Exception e){
            System.debug('Queue Error => ' + e.getMessage());
        }
    }
    
    private void enqueueNext(){
        if(!tdIds.isEmpty()){
            System.enqueueJob(new OzonetelMessageOnTD_Scheduled(tdIds));
        }
    }
    
    private String getPhone(Test_Drive__c td){
        if(td.Lead__r.Phone != null){
            return '91' + td.Lead__r.Phone;
        }
        if(td.Opportunity__r.Phone__c != null){
            return '91' + td.Opportunity__r.Phone__c;
        }
        if(td.Opportunity__r.Account.Phone != null){
            return '91' + td.Opportunity__r.Account.Phone;
        }
        return null;
    }
    
    private void sendWhatsApp(Test_Drive__c td, Pin_Code__c pin, String phone){
        try{
            Ozontel_Whatsaap_Msg__c config = 
                Ozontel_Whatsaap_Msg__c.getInstance('_test_ride_scheduled_message');
            
            if(config == null) return;
            
            HttpRequest req = new HttpRequest();
            req.setEndpoint(config.End_Point__c);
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
                        '1' => formattedDate,
                        '2' => pin.Dealer_Service_Center__r.Store_Name__c
                    },
                    'buttonParameters' => new List<Object>{
                        new Map<String, Object>{
                            'type' => 'button',
                            'index' => '0',
                            'sub_type' => 'URL',
                            'parameters' => new List<Object>{
                                new Map<String, Object>{
                                    'type' => 'text',
                                    'text' => pin.Store_Location__c
                                }
                            }
                        }
                    }
                }
            };
            
            req.setBody(JSON.serialize(bodyMap));
            
            Http http = new Http();
            HttpResponse res = http.send(req);
            
            handleResponse(req, res, phone,config,td);//changed by Aniket on 21/04/2026
            
        }catch(Exception e){
            System.debug('Callout Error => ' + e.getMessage());
        }
    }
    
    private void handleResponse(HttpRequest req, HttpResponse res, String phone,Ozontel_Whatsaap_Msg__c config,Test_Drive__c td){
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
                String msg_id = String.valueOf(responseMap.get('id'));//added by Aniket on 21/04/2026
                
                if(status != null && status.toLowerCase() == 'success'){
                    System.debug('Message ===> ' + message);
                    insertLog(req, res, 'Success', phone);
                    createMessageManagerRecord(td.Lead__c,msg_id,config.Template_Name__c,message);//added by Aniket on 21/04/2026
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
            logObj.Response_Payload__c = responseBody;
            logObj.Phone__c =phone;
            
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