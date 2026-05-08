@IsTest
public class ServiceAppointmentAPIToGetCustomer_Test {
    @IsTest
    static void coverMethod(){
        Account testAccount = new Account(Name = 'Test Account',Type='Customer',Phone='0987654321',Center_Code__c='292001',Email__c='test@example.com');
        insert testAccount;
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        RestContext.request = req;
        RestContext.response = res;
        
        Map<String,Object> payload = new Map<String,Object>();
        payload.put('phone_number','0987654321');
        payload.put('call_id','OZO123456789');
        
        String body = JSON.serialize(payload);
        req.requestBody = Blob.valueOf(body);
        
        Test.startTest();
        ServiceAppointmentAPIToGetCustomer.getCustomerDetails();
        Test.stopTest();
        
        
    }
    @IsTest
    static void coverErrorMethod(){
        Account testAccount = new Account(Name = 'Test Account',Type='Dealer',Phone='0987654321',Center_Code__c='292001',Email__c='test@example.com');
        insert testAccount;
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        RestContext.request = req;
        RestContext.response = res;
        
        Map<String,Object> payload = new Map<String,Object>();
        payload.put('phone_number_7','0987652');
        payload.put('call_id','OZO123456789');
        
        String body = JSON.serialize(payload);
        req.requestBody = Blob.valueOf(body);
        req.requestURI='/services/apexrest/createSubscription';
        
        Test.startTest();
        ServiceAppointmentAPIToGetCustomer.getCustomerDetails();
        Test.stopTest();
        
        
    }
    @IsTest
    static void coverExceptionFlow(){
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        RestContext.request = req;
        RestContext.response = res;
        
        req.requestBody = Blob.valueOf('INVALID_JSON');
        
        Test.startTest();
        ServiceAppointmentAPIToGetCustomer.getCustomerDetails();
        Test.stopTest();
       
        System.assertEquals(500, res.statusCode);
        System.assert(res.responseBody != null);
        
        String responseStr = res.responseBody.toString();
        System.assert(responseStr.contains('error'));
    }
    
}