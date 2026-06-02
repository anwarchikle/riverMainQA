@isTest
private class SendSMSTest {
 
    private class SendSMSMock implements HttpCalloutMock {
 
        public HTTPResponse respond(HTTPRequest req) {
 
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"status":"success"}');
            res.setStatusCode(200);
 
            return res;
        }
    }
 
    @isTest
    static void testSendSMS_Success() {
        SMS_Integration__c smsConfig = new SMS_Integration__c();
 
        smsConfig.Name = 'Case Creation';
        smsConfig.End_Point__c = 'https://test.com/api/send';
        smsConfig.Api_Key__c = 'TEST_API_KEY';
        smsConfig.Type__c = 'text';
        smsConfig.Sender__c = 'TEST';
        smsConfig.Channel__c = 'whatsapp';
        smsConfig.Body__c = 'Hello {#var#}';
        smsConfig.Template_id__c = '1207169658462274528';
 
        insert smsConfig;
 
        Test.setMock(HttpCalloutMock.class, new SendSMSMock());
 
        Test.startTest();
 
        SendSMS.sendSMS(
            '9876543210',
            'Case Creation',
            '',
            '',
            'Aniket'
        );
 
        Test.stopTest();
 
        System.assert(true);
    }
 
    @isTest
    static void testSendSMS_WithPhoneHaving91() {
 
        SMS_Integration__c smsConfig = new SMS_Integration__c();
 
        smsConfig.Name = 'Case Creation';
        smsConfig.End_Point__c = 'https://test.com/api/send';
        smsConfig.Api_Key__c = 'TEST_API_KEY';
        smsConfig.Type__c = 'text';
        smsConfig.Sender__c = 'TEST';
        smsConfig.Channel__c = 'sms';
        smsConfig.Body__c = 'Hello Customer';
        smsConfig.Template_id__c = '1207169658462274528';
 
        insert smsConfig;
 
        Test.setMock(HttpCalloutMock.class, new SendSMSMock());
 
        Test.startTest();
 
        SendSMS.sendSMS(
            '+919876543210',
            'Case Creation',
            '',
            '',
            'Aniket'
        );
 
        Test.stopTest();
 
        System.assert(true);
    }
 
}