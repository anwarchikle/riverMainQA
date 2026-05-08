@IsTest
public class RSATokenManager_Test {
    @IsTest
    static void coverMethods(){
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
        
        Test.startTest();
        
        RSATokenManager.generateToken(r);
        
        r.Access_Token__c = null;
        update r;
        RSATokenManager.generateToken(r);
        
        r.Access_Token__c = 'test';
        r.Last_Access_Token_Generation_Time__c = System.now().addDays(-8);
        r.Last_Refresh_Token_Generation_Time__c = System.now().addDays(-23);
        update r;
        RSATokenManager.generateToken(r);
        
        r.Access_Token__c = 'test';
        r.Last_Access_Token_Generation_Time__c = System.now().addDays(-8);
        r.Last_Refresh_Token_Generation_Time__c = System.now().addDays(-31);
        update r;
        
        RSATokenManager.generateToken(r);
        
        Test.stopTest();
    }

}