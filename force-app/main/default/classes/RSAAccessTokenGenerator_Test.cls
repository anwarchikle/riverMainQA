@IsTest
public class RSAAccessTokenGenerator_Test {
    @IsTest
    static void coverSuccessMethods(){
        
        RSA_Token_Manager__c r = new RSA_Token_Manager__c();
        r.Access_Token__c = 'test123';
        r.Refresh_Token__c = 'refresh123';
        r.Last_Access_Token_Generation_Time__c = System.now().addHours(-2);
        r.Last_Refresh_Token_Generation_Time__c = System.now().addDays(-10);
        insert r;
        
        RSA_Client_Creds__c creds = new RSA_Client_Creds__c();
        creds.Name = 'RSA Creds';
        creds.Base_URL__c = 'https://www.test.com';
        creds.Client_Id__c = 'cli123';
        creds.Client_Secret__c = 'cse123';
        creds.Key_Id__c = 'key123';
        insert creds;
        
        Test.setMock(HttpCalloutMock.class, new HttpCalloutMockAccessToken());  
        
        Test.startTest();
        RSAAccessTokenGenerator.generateAccessAndRefreshToken('generateBothAccessAndRefreshToken',r);
        
        RSAAccessTokenGenerator.generateAccessAndRefreshToken('shutUp',r);
        
        Test.stopTest();
        
    }
     public class HttpCalloutMockAccessToken implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HTTPResponse res = new HTTPResponse();
            res.setStatusCode(201);
            res.setBody('{"status":true,"message":"Authorization Successful","data":{"clientId":"5e041823-bcb9-4f0e-a98b-e812dc662d0f","token":"eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpZCI6MTIyODA3LCJyb2xlIjoiY2xpZW50X2FkbWluIiwiaWF0IjoxNzc2Njg4NjI2LCJleHAiOjE3NzcyOTM0MjZ9.mk6D-DbP3kAkEcIK1qYhXbKwj7lA5VohprmYnicf7MY","refreshToken":"eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpZCI6MTIyODA3LCJ1dWlkIjoiNzJmMGQ0YTMtMzY4Ny00YTk5LTk1YWYtYzQxZDNmNDlmYTQ1IiwiaWF0IjoxNzc2Njg4NjI2LCJleHAiOjE3NzkyODA2MjZ9.L8GPHVTavAxEsHMPVnR5As_M8-hLPtHY8aPDQk4KwlM"}}');
            return res;
        }
    }

}