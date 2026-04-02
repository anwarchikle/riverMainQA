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
            if(tdIds.isEmpty()) return;
            Id currentTdId = tdIds.remove(0);
            
            Test_Drive__c td = [SELECT Id, Test_Ride_Date__c, Lead__r.Phone,Lead__r.PostalCode,Opportunity__c,Opportunity__r.Phone__c,Opportunity__r.Account.Phone FROM Test_Drive__c WHERE Id = :currentTdId LIMIT 1];
            
            Pin_Code__c pinCode = [SELECT Id,Name,Store_Location__c,Dealer_Service_Center__c,Dealer_Service_Center__r.Store_Name__c FROM Pin_Code__c Where Area_Pincode__c =: td.Lead__r.PostalCode LIMIT 1];
            
            if((td.Lead__r.Phone != null || td.Opportunity__r.Phone__c != null || td.Opportunity__r.Account.Phone != null) && pinCode.Store_Location__c != null){
                sendWhatsApp(td,pinCode);
            }
            
            if(!tdIds.isEmpty()){
                System.enqueueJob(new OzonetelMessageOnTD_Scheduled(tdIds));
            }
        }catch(Exception e){
            System.debug('Callout Error => ' + e.getMessage());
        }
    }
    
    private void sendWhatsApp(Test_Drive__c td, Pin_Code__c pin){
        System.debug('OzonetelMessageOnTD_Scheduled Being called===>');
        try{
            Http http = new Http();
            HttpRequest req = new HttpRequest();
            
            req.setEndpoint('https://in1-ccaaspro.ozonetel.com/whatsApp_API/v1/WhatsAppSendOzoneV2/reply');
            req.setMethod('POST');
            
            req.setHeader('apikey', 'KK47b958dee3505cf2e2c6391c27bbaba4');
            req.setHeader('Content-Type', 'application/json');
            
            String phone = '91';
            if(td.Lead__r.Phone != null){
                phone += td.Lead__r.Phone;
            }else if(td.Opportunity__r.Phone__c != null){
                phone += td.Opportunity__r.Phone__c;
            }else if(td.Opportunity__r.Account.Phone != null){
                phone += td.Opportunity__r.Account.Phone;
            }
            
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
                                'name' => '_test_ride_scheduled_message',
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
            });
            
            req.setBody(body);
            HttpResponse res = http.send(req);
            
            System.debug('Response => ' + res.getBody());
            
        }
        catch(Exception e){
            System.debug('Callout Error => ' + e.getMessage());
        }
    }
}