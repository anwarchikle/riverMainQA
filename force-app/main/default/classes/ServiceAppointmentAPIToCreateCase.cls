@RestResource (urlMapping='/case/create')
global without sharing class ServiceAppointmentAPIToCreateCase {
    @HttpPost
    global static void createCase(){
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        Account a;
        Vehicle v;
        Contact con;

        try{
            String reqBody = req.requestBody != null ? req.requestBody.toString() : '';
            Map<String,Object> reqMap = (Map<String,Object>) JSON.deserializeUntyped(reqBody);

            String customer_id = reqMap.containsKey('customer_id') ? (String) reqMap.get('customer_id') : '';

            List<Account> accList = [SELECT Id FROM Account WHERE Type = 'Customer' AND Id=:customer_id LIMIT 1];
            if(accList.isEmpty()){
                res.statusCode = 404;
                res.responseBody = responseHandler('error','','No Customer Account Found');
                return;
            }
            a = accList[0];

            List<Contact> conList = [SELECT Id FROM Contact WHERE AccountId=:a.Id AND Primary_Contact__c = true LIMIT 1];
            if(conList.isEmpty()){
                res.statusCode = 400;
                res.responseBody = responseHandler('error','','No Primary Contact Found');
                return;
            }
            con = conList[0];

            List<Vehicle> vehicleList = [SELECT Id,Dealer__r.Service_Center__c FROM Vehicle WHERE CurrentOwnerId=:a.Id LIMIT 1];
            if(vehicleList.isEmpty()){
                res.statusCode = 400;
                res.responseBody = responseHandler('error','','No Vehicle Found for Customer');
                return;
            }
            v = vehicleList[0];

            Case c = new Case();
            c.AccountId = a.Id;
            c.Case_Type__c = 'Service Appointment';
            c.Case_Category__c = 'Service Appointment';
            c.Status = 'Open';
            c.Origin = 'Phone';
            c.Description = 'Service Appointment From Ozonetel IVR';
            c.Vehicle__c = v.Id;
            c.ContactId = con.Id;
            c.Assign_to_Dealer__c = v.Dealer__r.Service_Center__c;

            insert c;

            res.statusCode = 200;
            res.responseBody = responseHandler('success',String.valueOf(c.Id),'');

        }catch(Exception e){
            System.debug('Error Occurred===>'+e.getMessage()+ ' at Line Number===>'+e.getLineNumber());
            res.statusCode = 500;
            res.responseBody = responseHandler('error','',String.valueOf(e.getMessage()));
        }
    }

    private static Blob responseHandler(String status,String case_id,String message){
        try{
            Map<String,Object> payload = new Map<String,Object>();
            if(String.isBlank(message)){
                payload.put('case_id',case_id);
            }else{
                payload.put('message',message);
            }
            payload.put('status',status);

            return Blob.valueOf(JSON.serialize(payload));

        }catch(Exception e){
            System.debug('Error Occurred===>'+e.getMessage() + ' at Line Number===>'+e.getLineNumber());
            return null;
        }
    }
}