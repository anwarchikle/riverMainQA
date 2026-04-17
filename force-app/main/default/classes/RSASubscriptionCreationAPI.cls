/**
 * @description       : 
 * @author            : Aniket Karmakar
 * @group             : 
 * @last modified on  : 04-16-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
@RestResource(urlMapping = '/createSubscription/*')
global without sharing class RSASubscriptionCreationAPI {
    @HttpPost
    global static void createSubscription(){
         RestRequest req = RestContext.request;
         RestResponse res = RestContext.response;
         Vehicle v ;
         String vin;
        try{
            String reqBody = req.requestBody != null ? req.requestBody.toString() : '';

            vin = req.requestURI.subString(req.requestURI.lastIndexOf('/')+1);
            System.debug('Vehicle Identification Number Is ==>'+ vin);

            if(String.isBlank(vin) || vin == null){
                res.statusCode=400;
                res.responseBody = responseMethod(false,vin,'Vin was not provided');
                return;
            }

            List<Vehicle> vehicleList = [SELECT Id,VehicleIdentificationNumber,RSA_Activation__c,RSA_Certificate__c,RSA_End_Date__c,RSA_Start_Date__c,RSA_Subscription_ID__c FROM Vehicle WHERE VehicleIdentificationNumber=:vin LIMIT 1];
            if(vehicleList.isEmpty()){
                res.statusCode=400;
                res.responseBody = responseMethod(false,vin,'No Vehicle Was Found with the Provided vin');
                return;
            }
            v=vehicleList[0];
            Map<String,Object> reqMap = (Map<String,Object>) JSON.deserializeUntyped(reqBody);
            if(!reqMap.containsKey('data')){
                res.statusCode=400;
                res.responseBody = responseMethod(false,vin,'Data is not provided');
                return;
            }

           Map<String,Object> actualData = (Map<String,Object>) reqMap.get('data');

           if(!actualData.containsKey('subscriptionId')){
                res.statusCode=400;
                res.responseBody = responseMethod(false,vin,'subscriptionId is mandatory');
                return;
           }else if(!actualData.containsKey('startDate')){
                res.statusCode=400;
                res.responseBody = responseMethod(false,vin,'startDate is mandatory');
                return;
           }else if(!actualData.containsKey('expiryDate')){
                res.statusCode=400;
                res.responseBody = responseMethod(false,vin,'expiryDate is mandatory');
                return;
           }else if(!actualData.containsKey('certificateUrl')){
                 res.statusCode=400;
                res.responseBody = responseMethod(false,vin,'certificateUrl is mandatory');
                return;
           }

           String startDate  = (String) actualData.get('startDate');
           String expiryDate = (String) actualData.get('expiryDate');
           Integer subscriptionId = (Integer) actualData.get('subscriptionId');
           String certificateUrl = (String) actualData.get('certificateUrl');
           
           v.RSA_Start_Date__c = startDate;
           v.RSA_End_Date__c = expiryDate;
           v.RSA_Subscription_ID__c = subscriptionId;
           v.RSA_Certificate__c = certificateUrl;

           update v;
           
            res.statusCode=200;
            res.responseBody = responseMethod(true,vin,'Subscription created successfully');



        }catch(Exception e){
            System.debug('Error Occured ===> '+ e.getMessage() + ' at Line Number ==> '+e.getLineNumber());
        }
    }
    private static Blob responseMethod(Boolean successOrFailure,String vin,String message){
        try{
            Map<String,Object> payload = new Map<String,Object>();
            Map<String,Object> data = new Map<String,Object>();
            data.put('message',message);

            if(String.isNotBlank(vin)){
               data.put('vehicleChassisNo',vin);
            }
            
            payload.put('data',data);
            payload.put('success',successOrFailure);

            Blob responseBody = Blob.valueof(JSON.serializePretty(payload));

            System.debug('responseBody====>'+JSON.serializePretty(payload));

            return responseBody;

        }catch(Exception e){
            System.debug('Error Occured===>'+e.getMessage() + ' at Line Number==>'+e.getLineNumber());
            return null;
        }
    }
}