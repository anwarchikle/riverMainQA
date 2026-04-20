/**
 * @description       : 
 * @author            : Aniket Karmakar
 * @group             : 
 * @last modified on  : 04-15-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public without sharing class RSASubscriptionCreationQueueable implements Queueable, Database.allowsCallouts{
    private List<Id> orderIds;
    private Map<Id,RSASubscriptionCreation.rsaWrapper> wrapperValues;
    public RSASubscriptionCreationQueueable(List<Id> orderIds,Map<Id,RSASubscriptionCreation.rsaWrapper> wrapperValues) {
       this.orderIds = orderIds;
       this.wrapperValues = wrapperValues;
    }
    public void execute(QueueableContext qc){
         if(!orderIds.isEmpty()){
            Id currentOrderId = orderIds.remove(0);

            System.debug('currentOrderId from RSASubscriptionCreationQueueable===>'+currentOrderId);

            System.debug('Anwar needs to take pull');
            
            
            if(currentOrderId != null && wrapperValues!=null){
                createSubscription(currentOrderId,wrapperValues);
            }
            if(!orderIds.isEmpty() && !Test.isRunningTest()){
                System.enqueueJob(new RSASubscriptionCreationQueueable(orderIds,wrapperValues));
            }
            
    }
    }
    public static Integer getPlanList(String token){
            RSA_Client_Creds__c r = RSA_Client_Creds__c.getInstance('RSA Creds');

            String base_url = r.Base_URL__c;
            String client_id = r.Client_Id__c;
            String client_secret = r.Client_Secret__c;
            String key_id = r.Key_Id__c;

        try{


            Http http = new Http();
            HttpRequest req = new HttpRequest();
            req.setEndpoint(base_url+'/api/order/client/tieup/tagged/subscription-plans?clientId='+client_id);
            req.setMethod('GET');
            req.setHeader('Content-Type','application/json');
            req.setHeader('key-id',key_id);
            req.setHeader('Authorization','Bearer '+token);

            HttpResponse res = http.send(req);
            if(res.getStatusCode() == 200 || res.getStatusCode() == 201){
                Map<String,Object> responseMap = (Map<String,Object>) JSON.deserializeUntyped(res.getBody());
                if(responseMap.containsKey('data')){
                    List<Object> dataList = (List<Object>) responseMap.get('data');
                    Integer planId;
                    if(!dataList.isEmpty()){
                        Map<String, Object> firstDataItem = (Map<String, Object>) dataList[0];
                        planId = (Integer) firstDataItem.get('planId');
                        System.debug('planId===>'+planId);
                        return planId;
                    }
                }
            }
            return null;


        }catch(Exception e){
            System.debug('Error Occured===>'+e.getMessage() + ' at Line Number===>'+e.getLineNumber());
            return null;
        }
}
 public static void createSubscription(Id currentOrderId,Map<Id,RSASubscriptionCreation.rsaWrapper> c){
            System.debug('createSubscription is being invoked');
            RSA_Client_Creds__c r = RSA_Client_Creds__c.getInstance('RSA Creds');

            String base_url = r.Base_URL__c;
            String client_id = r.Client_Id__c;
            String client_secret = r.Client_Secret__c;
            String key_id = r.Key_Id__c;
     
             RSA_Token_Manager__c tokenRec = [
                 SELECT Id, Access_Token__c, Refresh_Token__c,
                 Last_Access_Token_Generation_Time__c,
                 Last_Refresh_Token_Generation_Time__c
                 FROM RSA_Token_Manager__c LIMIT 1
             ];

            String token = RSATokenManager.generateToken(tokenRec);
            System.debug('Token===>'+token);
    try{
        Http http = new Http();
        HttpRequest req = new HttpRequest();

        Map<String,Object> payload = new Map<String,Object>();
        payload.put('purchaseThrough',System.Label.RSApurchaseThrough);
        payload.put('planId',getPlanList(token));
        payload.put('sellerId',Integer.valueof(System.Label.RSAsellerId));
        payload.put('vehicleRegNo',c.get(currentOrderId).vrn);
        payload.put('vehicleChassisNo',c.get(currentOrderId).vin);
        payload.put('vehicle','River-Indie');//HardCoded For Now
        payload.put('customerMobileNo',c.get(currentOrderId).customerPhone);
        payload.put('customerName',c.get(currentOrderId).customerName);
        payload.put('clientId',client_id);

        String body = JSON.serializePretty(payload);

        System.debug('Body for Creating Subscription ===>'+body);

        req.setBody(body);
        req.setMethod('POST');
        req.setHeader('key-id',key_id);
        req.setHeader('Content-Type','application/json');
        req.setHeader('Authorization','Bearer '+token);
        req.setEndpoint(base_url+'/api/order/client/tieup/subscription-creation-new');

        HttpResponse res = http.send(req);

        if(res.getStatusCode() == 200 || res.getStatusCode() == 201){
            Map<String,Object> responseMap = (Map<String,Object>) JSON.deserializeUntyped(res.getBody());
            if(responseMap.containsKey('data')){
                Map<String,Object> dataMap = (Map<String,Object>) responseMap.get('data');

                List<Vehicle> vehicleList = [SELECT Id,RSA_Start_Date__c,RSA_End_Date__c,RSA_Subscription_ID__c,RSA_Activation__c,VehicleIdentificationNumber FROM Vehicle WHERE VehicleIdentificationNumber =:c.get(currentOrderId).vin LIMIT 1];
                if(vehicleList.isEmpty()) return;

                Vehicle v = vehicleList[0];
                v.RSA_Activation__c = true;
                v.RSA_Start_Date__c = dataMap.containsKey('startDate') ? (String)dataMap.get('startDate') : 'Not Available';
                v.RSA_End_Date__c = dataMap.containsKey('expiryDate') ? (String)dataMap.get('expiryDate') : 'Not Available';
                v.RSA_Subscription_ID__c = dataMap.containsKey('subscriptionId') ? (Integer)dataMap.get('subscriptionId') : null;
                v.RSA_Certificate__c = dataMap.containsKey('certificateUrl') ? (String)dataMap.get('certificateUrl') : 'No PDF Found';
                update v;
                
                List<Order> ordList = [SELECT Id,RSA_Subscription_Creation_Status__c FROM Order WHERE Id=:currentOrderId LIMIT 1];
                Order ord = ordList[0];
                ord.RSA_Subscription_Creation_Status__c = 'Success';
                update ord;
                
                if(tokenRec != null){
                    update tokenRec;
                }

                System.debug('Certificate===>'+dataMap.get('certificateUrl'));
            }
        }else{
            System.debug('Error Body ====> '+res.getBody());
        }

        

    }catch(Exception e){
        System.debug('Error Occured==>'+e.getMessage() + ' at line number ===>'+e.getLineNumber());
    }
 }
}