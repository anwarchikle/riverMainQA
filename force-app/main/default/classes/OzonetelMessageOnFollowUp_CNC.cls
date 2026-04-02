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

        if(followUpIds.isEmpty()) return;

        Id currentId = followUpIds.remove(0);

        Follow_Up__c fu = [
            SELECT Id,
                   Lead__r.Phone,
                   Opportunity__r.Phone__c,
                   Opportunity__r.Account.Phone
            FROM Follow_Up__c
            WHERE Id = :currentId
            LIMIT 1
        ];

        String phone;
        if(fu.Lead__r != null && fu.Lead__r.Phone != null){
            phone = '91' + fu.Lead__r.Phone;
        }else if(fu.Opportunity__r != null && fu.Opportunity__r.Phone__c != null){
            phone = '91' + fu.Opportunity__r.Phone__c;
        }else if(fu.Opportunity__r != null && fu.Opportunity__r.Account != null && fu.Opportunity__r.Account.Phone != null){
            phone = '91' + fu.Opportunity__r.Account.Phone;
        }

        if(phone != null){
            sendWhatsApp(phone);
        }

        if(!followUpIds.isEmpty()){
            System.enqueueJob(new OzonetelMessageOnFollowUp_CNC(followUpIds));
        }
    }

    private void sendWhatsApp(String phone){
        try{
            Http http = new Http();
            HttpRequest req = new HttpRequest();

            req.setEndpoint('https://in1-ccaaspro.ozonetel.com/whatsApp_API/v1/WhatsAppSendOzoneV2/reply');
            req.setMethod('POST');

            req.setHeader('apikey', 'KK47b958dee3505cf2e2c6391c27bbaba4');
            req.setHeader('Content-Type', 'application/json');

            String body = JSON.serialize(new Map<String, Object>{
                'recipient' => new Map<String, Object>{
                    'id' => phone
                },
                'kookoo_id' => 'OZNTLWA:918197205802',
                'type' => 'template',
                'template' => new Map<String, Object>{
                    'name' => 'unable_to_connect_call_message_',
                    'language' => 'en_US',
                    'parameters' => new Map<String, Object>()
                }
            });

            req.setBody(body);

            HttpResponse res = http.send(req);
            System.debug('CNC Response => ' + res.getBody());

        }catch(Exception e){
            System.debug('CNC Callout Error => ' + e.getMessage());
        }
    }
}