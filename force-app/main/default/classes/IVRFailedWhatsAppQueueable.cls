public class IVRFailedWhatsAppQueueable implements Queueable, Database.AllowsCallouts {

    private List<Id> leadIds;
    public IVRFailedWhatsAppQueueable(List<Id> leadIds){
        this.leadIds = leadIds;
    }

    public void execute(QueueableContext qc){

        try{

            if(leadIds == null || leadIds.isEmpty()) return;

            Id currentLeadId = leadIds.remove(0);

            Lead l = [SELECT Id, Phone FROM Lead WHERE Id = :currentLeadId LIMIT 1];

            System.debug('Lead :: ' + l);

            if(String.isNotBlank(l.Phone)){
                sendWhatsApp(l.Phone);
            }
            enqueueNext();
        }catch(Exception e){
            System.debug('Queue Error :: ' + e.getMessage());
            System.debug('Line Number :: ' + e.getLineNumber());
        }
    }

    private void enqueueNext(){
        if(!leadIds.isEmpty() && !Test.isRunningTest()){
            System.enqueueJob(new IVRFailedWhatsAppQueueable(leadIds));
        }
    }

    public static void sendWhatsApp(String phoneNumber){
        System.debug('Phone Number :: ' + phoneNumber);

        try{

            Ozontel_Whatsaap_Msg__c config = Ozontel_Whatsaap_Msg__c.getInstance('schedule_test_ride_alq');

            System.debug('Config :: ' + config);

            if(config == null){
                System.debug('WhatsApp Config Not Found');
                return;
            }

            Map<String,Object> payload = new Map<String,Object>();

            Map<String,Object> template = new Map<String,Object>();

            template.put('parameters',new Map<String,Object>());

            template.put('language','en_US');

            template.put('name',config.Template_Name__c);

            Map<String,Object> recipient =
                new Map<String,Object>();

            recipient.put('id','91' + phoneNumber);

            payload.put('template', template);
            payload.put('type', 'template');
            payload.put('kookoo_id','OZNTLWA:918951404816');
            payload.put('recipient',recipient);

            String body = JSON.serialize(payload);

            System.debug('Payload :: ' +JSON.serializePretty(payload));

            HttpRequest req = new HttpRequest();

            req.setEndpoint(config.End_Point__c);
            req.setMethod('POST');
            req.setHeader('apikey',config.Api_Key__c);
            req.setHeader('Content-Type','application/json');
            req.setBody(body);

            Http http = new Http();
            HttpResponse res = http.send(req);

            System.debug('Status Code :: ' +res.getStatusCode());
            System.debug('Response :: ' +res.getBody());

            if(res.getStatusCode() == 200){

                Map<String,Object> responseMap = (Map<String,Object>)JSON.deserializeUntyped(res.getBody());
                if(responseMap.containsKey('status') && String.valueOf(responseMap.get('status')) == 'success'){
                    System.debug('WhatsApp Message Sent Successfully');
                }else{
                    System.debug('WhatsApp Failed :: ' +res.getBody());
                }
            }else{
                System.debug('API Error :: ' +res.getBody());
            }
        }catch(Exception e){
            System.debug('Error :: ' +e.getMessage());
            System.debug('Line Number :: ' +e.getLineNumber());
        }
    }
}