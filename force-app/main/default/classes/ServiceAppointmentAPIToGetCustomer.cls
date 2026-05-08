/**
 * @description       : 
 * @author            : Aniket Karmakar
 * @group             : 
 * @last modified on  : 04-30-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
@RestResource(urlMapping = '/customer/lookup')
global without sharing class ServiceAppointmentAPIToGetCustomer {
    @HttpGet
    global static void getCustomerDetails(){

        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        Account a;
        Vehicle v;
        Account serviceCentre; 
        
        try{

            String reqBody = req.requestBody != null ? req.requestBody.toString() : '';
            requestWrapper reqMap = (requestWrapper) JSON.deserialize(reqBody,requestWrapper.class);
            
            String phone = reqMap.phone_number;
            String call_id = reqMap.call_id;
            List<Account> accountList = [SELECT Id,Phone,Type,Name FROM Account WHERE Phone=:phone AND Type = 'Customer' LIMIT 1];
            if(accountList.isEmpty()){
                res.statusCode = 404;
                res.responseBody = responseHandler('success',false,'','');
                return;
            }
            a = accountList[0];
            res.statusCode = 200;
            res.responseBody = responseHandler('success',true,a.Id,a.Name);
            


        }catch(Exception e){
            System.debug('Error Occurred===>'+e.getMessage()+' at line number===>'+e.getLineNumber());
            res.statusCode = 500;
            res.responseBody = errorRes(String.valueOf(e.getMessage()));
        }
    }

   private static Blob responseHandler(String status,Boolean exists,String customer_id,String name){
    try{
        Map<String,Object> payload = new Map<String,Object>();
        if(String.isNotBlank(customer_id) && String.isNotBlank(name)){
            payload.put('name',name);
            payload.put('customer_id',customer_id);
            
        }
         payload.put('exists',exists);
         payload.put('status',status);

         String body = JSON.serialize(payload);
         return Blob.valueOf(body);


    }catch(Exception e){
        System.debug('Error Occurred===>'+e.getMessage() + ' at Line Number ===>'+e.getLineNumber());
        return null;
    }
   } 
   private static Blob errorRes(String message){
    try{
        Map<String,Object> payload = new Map<String,Object>();
        payload.put('status','error');
        payload.put('message',message);
        
        String body = JSON.serialize(payload);
        return Blob.valueOf(body);

    }catch(Exception e){
        System.debug('Error Occurred===>'+e.getMessage() + ' at Line Number===>'+e.getLineNumber());
        return null;
    }
   }

   public class requestWrapper{
      public string phone_number{get; set;}
      public string call_id{get;set;}
   }
}