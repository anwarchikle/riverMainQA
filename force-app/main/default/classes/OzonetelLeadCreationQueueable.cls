public class OzonetelLeadCreationQueueable implements Queueable, Database.allowsCallouts{
    private List<Id> leadIds;
    private Boolean sendAgain;
    
    public OzonetelLeadCreationQueueable(List<Id> leadIds,Boolean sendAgain){
        this.leadIds = leadIds;
        this.sendAgain= sendAgain;
    }
    
    public void execute(QueueableContext qc){
        try{
            Id currentLeadId = leadIds.remove(0);
            
            List<Lead> leadList = [SELECT Id,Status,IsConverted,Phone,Name,Company,PostalCode FROM Lead WHERE Id=:currentLeadId LIMIT 1];
            if(!leadList.isEmpty()){
                Lead l = leadList[0];
                if((l.Status == 'New' || sendAgain == true) && l.IsConverted == false){
                    createLeadOnOzonetel(l);
                }
                if(!leadIds.isEmpty() && !Test.isRunningTest()){
                    System.enqueueJob(new OzonetelLeadCreationQueueable(leadIds,sendAgain));
                }
            }            
        }catch(Exception e){
            System.debug('Error Occured==>'+e.getMessage());
            System.debug('Error Line Number Is ====>'+e.getLineNumber());
        }
    }
    
    public static void createLeadOnOzonetel(Lead l){
        List<Ozonetel_Lead_Creation_Details__c> details = Ozonetel_Lead_Creation_Details__c.getAll().values();
        Ozonetel_Lead_Creation_Details__c r = Ozonetel_Lead_Creation_Details__c.getInstance('Ozonetel Details');
        
        String baseURL      = r.Base_URL__c != '' || r.Base_URL__c != null ? r.Base_URL__c : 'Not Found';
        String userName     = r.User_Name__c != '' || r.User_Name__c != null ? String.valueof(r.User_Name__c) : 'Not Found';
        String campaignName = r.Campaign_Name__c != '' || r.Campaign_Name__c != null ? String.valueof(r.Campaign_Name__c) : 'Not Found';
        String apiKey       = r.API_Key__c != '' || r.API_Key__c != null ? String.valueof(r.API_Key__c) : 'Not Found';
        
        
        
        System.debug('baseURL==>'+baseURL);
        System.debug('userName===>'+userName);
        System.debug('campaignName===>'+campaignName);
        System.debug('apiKey===>'+apiKey);
        
        try{
            
            Http http = new Http();
            HttpRequest req = new HttpRequest();
            Map<String,Object> payload = new Map<String,Object>();
            payload.put('LeadName', l.Name != null || l.Name != '' ? String.valueof(l.Name) : 'Error');
            payload.put('Company',l.Company != null || l.Company != '' ? String.valueOf(l.Company) : 'Error');
            payload.put('action','START');
            payload.put('name',String.valueof(l.Id));
            payload.put('checkDuplicate',false);
            payload.put('phoneNumber',l.Phone!= null || l.Phone != '' ? String.valueof(l.Phone) : 'Error');
            payload.put('campaignName',campaignName);
            payload.put('userName',userName);
            payload.put('PostalCode',l.PostalCode);
            
            String finalPayload = JSON.serializePretty(payload);
            System.debug('Payload===>'+finalPayload);
            
            req.setEndpoint(baseURL+'/ca_apis/AddCampaignData');
            req.setHeader('Content-Type','application/json');
            req.setHeader('accept','application/json');
            req.setHeader('apiKey',apiKey);
            req.setMethod('POST');
            req.setBody(finalPayload);
            
            HttpResponse res = http.send(req);
            
            System.debug('Body===>'+res.getBody());
            if(res.getStatusCode() == 200 || res.getStatusCode() == 201){
                Map<String,Object> responseMap = (Map<String,Object>) JSON.deserializeUntyped(res.getBody());
                if(responseMap.containsKey('status')){
                    String status = (String)responseMap.get('status');
                    String message = (String)responseMap.get('message');
                    if(status =='Success'){
                        System.debug('Message==>'+message);
                    }
                }
            }else{
                System.debug('Some Error Occured===>');
            }
        }catch(Exception e){
            System.debug('Error Occured==>'+e.getMessage());
            System.debug('Error Line Number Is ====>'+e.getLineNumber());
        }
        
    }
    
}