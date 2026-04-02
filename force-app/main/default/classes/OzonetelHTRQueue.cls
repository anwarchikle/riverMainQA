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

        if(tdIds.isEmpty()) return;
        Id currentId = tdIds.remove(0);

        Test_Drive__c td = [SELECT Id, Test_Ride_Date__c,Lead__r.Phone,Opportunity__r.Phone__c,Opportunity__r.Account.Phone 
                            FROM Test_Drive__c WHERE Id = :currentId LIMIT 1];

        String phone;
        if(td.Lead__r != null && td.Lead__r.Phone != null){
            phone = '91' + td.Lead__r.Phone;
        }else if(td.Opportunity__r != null && td.Opportunity__r.Phone__c != null){
            phone = '91' + td.Opportunity__r.Phone__c;
        }else if(td.Opportunity__r != null && td.Opportunity__r.Account != null && td.Opportunity__r.Account.Phone != null){
            phone = '91' + td.Opportunity__r.Account.Phone;
        }

        if(phone != null){
            sendWhatsAppHTR(phone, td);
            sendWhatsAppConfirmation(phone, td);
        }

        if(!tdIds.isEmpty()){
            System.enqueueJob(new OzonetelHTRQueue(tdIds));
        }
    }

    private void sendWhatsAppHTR(String phone, Test_Drive__c td){
        try{
            Http http = new Http();
            HttpRequest req = new HttpRequest();

            req.setEndpoint('https://in1-ccaaspro.ozonetel.com/whatsApp_API/v1/WhatsAppSendOzoneV2/reply');
            req.setMethod('POST');

            req.setHeader('apikey', 'KK47b958dee3505cf2e2c6391c27bbaba4');
            req.setHeader('Content-Type', 'application/json');

            String formattedDate = td.Test_Ride_Date__c != null 
                ? td.Test_Ride_Date__c.format('dd-MM-yyyy') 
                : '';

            String body = JSON.serialize(new Map<String, Object>{
                'recipient' => new Map<String, Object>{
                    'id' => phone
                },
                'kookoo_id' => 'OZNTLWA:918197205802',
                'type' => 'template',
                'template' => new Map<String, Object>{
                    'name' => 'home_test_ride_is_scheduled',
                    'language' => 'en_US',
                    'parameters' => new Map<String, Object>{
                        '1' => formattedDate
                    }
                }
            });

            req.setBody(body);
            HttpResponse res = http.send(req);

            System.debug('HTR Response => ' + res.getBody());

        }catch(Exception e){
            System.debug('HTR Error => ' + e.getMessage());
        }
    }

    private void sendWhatsAppConfirmation(String phone, Test_Drive__c td){
        try{
            Http http = new Http();
            HttpRequest req = new HttpRequest();

            req.setEndpoint('https://in1-ccaaspro.ozonetel.com/whatsApp_API/v1/WhatsAppSendOzoneV2/reply');
            req.setMethod('POST');

            req.setHeader('apikey', 'KK47b958dee3505cf2e2c6391c27bbaba4');
            req.setHeader('Content-Type', 'application/json');

            String formattedDate = td.Test_Ride_Date__c != null 
                ? td.Test_Ride_Date__c.format('dd-MM-yyyy') 
                : '';

            String body = JSON.serialize(new Map<String, Object>{
                'recipient' => new Map<String, Object>{
                    'id' => phone
                },
                'kookoo_id' => 'OZNTLWA:918197205802',
                'type' => 'template',
                'template' => new Map<String, Object>{
                    'name' => 'htr_confirmation',
                    'language' => 'en_US',
                    'parameters' => new Map<String, Object>{
                        '1' => formattedDate
                    }
                }
            });

            req.setBody(body);
            HttpResponse res = http.send(req);

            System.debug('HTR Confirmation Response => ' + res.getBody());

        }catch(Exception e){
            System.debug('HTR Confirmation Error => ' + e.getMessage());
        }
    }
}