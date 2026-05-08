/**
 * @description       : 
 * @author            : Aniket Karmakar
 * @group             : 
 * @last modified on  : 04-29-2026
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
    public static Integer getPlanList(String token,Id currentOrderId){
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
            Map<String,Object> responseMap = (Map<String,Object>) JSON.deserializeUntyped(res.getBody());
            String message = responseMap.containsKey('message') ? (String) responseMap.get('message') : 'No Error Message Found';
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
        payload.put('planId',getPlanList(token,currentOrderId));
        //payload.put('sellerId',Integer.valueof(System.Label.RSAsellerId));
        payload.put('dealerRefNo',String.valueOf(c.get(currentOrderId).rsaSellerId));
        payload.put('sellerId',0);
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
                System.debug('v.RSA_Activation__c====>'+v.RSA_Activation__c);
                v.RSA_Activation__c = true;
                v.RSA_Start_Date__c = dataMap.containsKey('startDate') ? (String)dataMap.get('startDate') : 'Not Available';
                v.RSA_End_Date__c = dataMap.containsKey('expiryDate') ? (String)dataMap.get('expiryDate') : 'Not Available';
                v.RSA_Subscription_ID__c = dataMap.containsKey('subscriptionId') ? (Integer)dataMap.get('subscriptionId') : null;
                v.RSA_Certificate__c = dataMap.containsKey('certificateUrl') ? (String)dataMap.get('certificateUrl') : 'No PDF Found';
                update v;

                System.debug('v.RSA_Activation__c====>'+v.RSA_Activation__c);
                
                List<Order> ordList = [SELECT Id,RSA_Subscription_Creation_Status__c,RSA_Success__c FROM Order WHERE Id=:currentOrderId LIMIT 1];
                Order ord = ordList[0];
                ord.RSA_Subscription_Creation_Status__c = 'Success';
                ord.RSA_Success__c = 'Success';//added by Aniket on 27/04/2026
                update ord;
                
                if(tokenRec != null){
                    update tokenRec;
                }
                insertLogs(body,res.getBody(),'',currentOrderId,true);

                System.debug('Certificate===>'+dataMap.get('certificateUrl'));
            }
        }else{
            System.debug('Error is ===>'+res.getBody());
            Map<String,Object> responseMap = (Map<String,Object>) JSON.deserializeUntyped(res.getBody());
            String error_msg = responseMap.containsKey('message') ? (String)responseMap.get('message') : 'Error From Ready Assist'; 
            List<Order> ordList = [SELECT Id,RSA_Subscription_Creation_Status__c,RecordType.Name,OrderNumber,Status,RSA_Failure_Date__c FROM Order WHERE Id=:currentOrderId LIMIT 1];
            Order order = ordList[0];
            if(order.RecordType.Name == 'OTC'){
                sendFailureEmail(order,error_msg);
                order.Status = 'Pre Invoice';
                order.RSA_Subscription_Creation_Status__c = 'Failed';
                order.RSA_Success__c = 'Failed';//added by Aniket on 27/04/2026
                order.RSA_Failure_Date__c = System.now();
                update order;
            }else if(order.RecordType.Name == 'Vehicle'){
                sendFailureEmail(order,error_msg);
                order.RSA_Subscription_Creation_Status__c = 'Failed';
                order.RSA_Failure_Date__c = System.now();
                update order;
            }

            if(tokenRec != null){
                update tokenRec;
            }
            insertLogs(body,res.getBody(),error_msg,currentOrderId,false);
            
        }

        

    }catch(Exception e){
        System.debug('Error Occured==>'+e.getMessage() + ' at line number ===>'+e.getLineNumber());
    }
 }
 public static void sendFailureEmail(Order ord, String errorBody){
    try{
        User u = [SELECT Id, Name, Email FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

        String subject = 'RSA Subscription Failed - ' + ord.OrderNumber;

        String htmlBody = 
        '<html>' +
            '<body style="font-family: Arial, sans-serif; background-color:#f4f6f9; padding:20px;">' +

                '<div style="max-width:600px; margin:auto; background:white; padding:20px; border-radius:8px; box-shadow:0 2px 6px rgba(0,0,0,0.1);">' +

                    '<h2 style="color:#d32f2f; margin-bottom:10px;">⚠ RSA Subscription Failed</h2>' +

                    '<p style="font-size:14px; color:#333;">The system was unable to create an RSA subscription for the following order:</p>' +

                    '<table style="width:100%; border-collapse:collapse; margin-top:15px;">' +
                        '<tr>' +
                            '<td style="padding:10px; border:1px solid #ddd; font-weight:bold; background:#fafafa;">Order Number</td>' +
                            '<td style="padding:10px; border:1px solid #ddd;">' + ord.OrderNumber + '</td>' +
                        '</tr>' +
                        '<tr>' +
                            '<td style="padding:10px; border:1px solid #ddd; font-weight:bold; background:#fafafa;">Error</td>' +
                            '<td style="padding:10px; border:1px solid #ddd; color:#d32f2f;">' + errorBody + '</td>' +
                        '</tr>' +
                    '</table>' +

                    '<p style="margin-top:20px; font-size:13px; color:#555;">' +
                        'Please try again manually or wait for the system retry.' +
                    '</p>' +

                '</div>' +

            '</body>' +
        '</html>';

        List<OrgWideEmailAddress> oweaList = [SELECT Id FROM OrgWideEmailAddress WHERE Address = 'support@rideriver.com' LIMIT 1];
        System.debug('OrgWideEmailAddress List In Salesforce==>'+oweaList);
        
        List<String> errorMessageReceivers = System.Label.RSA_Email_Recepients.split(',');
        List<String> toAddresses = new List<String>();
        toAddresses.add(u.Email);
        toAddresses.addAll(errorMessageReceivers);

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(toAddresses);
        mail.setSubject(subject);
        mail.setHtmlBody(htmlBody);
        mail.setOrgWideEmailAddressId(oweaList[0].Id);

        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{mail});

    }catch(Exception e){
        System.debug('Email Error: ' + e.getMessage());
    }
}

public static void insertLogs(String reqBody,String resBody,String error,Id orderId,Boolean successOrfail){
    try{
        Integration_Log__c logObj = new Integration_Log__c(
            Integration_Type__c = 'RSA',
            Request_Payload__c = reqBody,
            Response_Payload__c = resBody,
            Error_Message__c = error,
            Status__c = successOrfail == true ? 'Success' : 'Failed',
            Order__c=orderId
        );
        insert logObj;

    }catch(Exception e){
        System.debug('Error Occurred ===>'+e.getMessage()+' at Line Number==>'+e.getLineNumber());
    }
}

}