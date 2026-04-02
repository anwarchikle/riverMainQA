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

        if(leadIds.isEmpty()) return;

        Id currentId = leadIds.remove(0);

        Lead l = [
            SELECT Id, Phone
            FROM Lead
            WHERE Id = :currentId
            LIMIT 1
        ];

        if(l.Phone != null){
            sendWhatsApp(l.Phone);
        }

        if(!leadIds.isEmpty()){
            System.enqueueJob(new OzonetelLeadClosedLostQueue(leadIds));
        }
    }

    private void sendWhatsApp(String phone){
        try{
            Http http = new Http();
            HttpRequest req = new HttpRequest();

            req.setEndpoint('https://in1-ccaaspro.ozonetel.com/whatsApp_API/v1/WhatsAppSendOzone/reply');
            req.setMethod('POST');

            req.setHeader('apikey', 'KK47b958dee3505cf2e2c6391c27bbaba4');
            req.setHeader('Content-Type', 'application/json');

            String finalPhone = '91' + phone;

            String body = JSON.serialize(new Map<String, Object>{
                'recipient' => new Map<String, Object>{
                    'id' => finalPhone
                },
                'kookoo_id' => 'OZNTLWA:918197205802',
                'type' => 'template',
                'template' => new Map<String, Object>{
                    'name' => 'cx_not_interested',
                    'language' => 'en_US',
                    'parameters' => new Map<String, Object>()
                }
            });

            req.setBody(body);

            HttpResponse res = http.send(req);
            System.debug('Response => ' + res.getBody());

        }catch(Exception e){
            System.debug('Callout Error => ' + e.getMessage());
        }
    }
}