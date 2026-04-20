public class IVRFailedWhatsAppQueueable implements Queueable,Database.allowsCallouts{
    private List<Id> leadIds;
    
    public IVRFailedWhatsAppQueueable(List<Id> leadIds){
        
        this.leadIds = leadIds;
        
    }
    public void execute(QueueableContext qc){
        try{
            String currentPhone;
            Id currentLeadId = leadIds.remove(0);
            Lead l = [SELECT Id,Phone FROM Lead WHERE Id =:currentLeadId LIMIT 1];
            currentPhone = l.Phone;
            
            System.debug('currentPhone===>'+l.Phone);
            
            if(currentPhone != ''){
                sendWhatsApp(currentPhone);
            }
            if(!leadIds.isEmpty() && !Test.isRunningTest()){
                System.enqueueJob(new IVRFailedWhatsAppQueueable(leadIds));
            }
        }catch(Exception e){
            System.debug('Error Occured==>'+e.getMessage());
            System.debug('Error Line Number Is ====>'+e.getLineNumber());
        }
    }
    public static void sendWhatsApp(String phoneNumber){
        
        System.debug('PhoneNumber===>'+phoneNumber);
        
        try{
            
            Map<String,Object> payload = new Map<String,Object>();
            Map<String,Object> template = new Map<String,Object>();
            template.put('parameters',new Map<String,Object>());
            template.put('language','en_US');
            template.put('name','schedule_test_ride_alq');
            
            Map<String,Object> recipient = new Map<String,Object>();
            recipient.put('id','91'+String.valueof(phoneNumber));
            
            payload.put('template',template);
            payload.put('type','template');
            payload.put('kookoo_id','OZNTLWA:918951404816');
            payload.put('recipient',recipient);
            
            String body = JSON.serialize(payload);
            
            System.debug('Payload is ===>'+JSON.serializePretty(payload));
            
            Http http = new Http();
            HttpRequest req = new HttpRequest();
            req.setEndpoint('https://in1-ccaaspro.ozonetel.com/whatsApp_API/v1/WhatsAppSendOzoneV2/reply');
            req.setMethod('POST');
            req.setHeader('apikey','KK47b958dee3505cf2e2c6391c27bbaba4');
            req.setHeader('Content-Type','application/json');
            req.setHeader('Cookie','PHPSESSID=33b3d2e99ec53c68aeaa20730d6ae9dd');
            req.setBody(body);
            
            HttpResponse res = http.send(req);
            if(res.getStatusCode()== 200){
                Map<String,Object> responseMap = (Map<String,Object>) JSON.deserializeUntyped(res.getBody());
                if(responseMap.containsKey('status') && (String) responseMap.get('status') == 'success'){
                    System.debug('WhatsApp Message for IVR Failed Successfully sent');
                }
            }else{
                System.debug('Error Occured During API call and the API resposne is ===>'+res.getBody());
            }
        }catch(Exception e){
            System.debug('Error Occured===>'+e.getMessage() + ' at line number===>'+e.getLineNumber());
        }
    }
    
}