@isTest
public class OzonetelOrderRTOQueueTest {

    @testSetup
    static void setupData(){

        Ozontel_Whatsaap_Msg__c config = new Ozontel_Whatsaap_Msg__c(
            Name = 'battery_care_rto',
            End_Point__c = 'https://test.com',
            Api_Key__c = 'testkey',
            Template_Name__c = 'battery_care_19_april'
        );
        insert config;

        Account acc = new Account(
            Name = 'Test Account',
            Phone = '7834878789'
        );
        insert acc;
    }

    @isTest
    static void testSuccessResponse(){

        Account acc = [
            SELECT Id
            FROM Account
            LIMIT 1
        ];

        Order ord = new Order(
            AccountId = acc.Id,
            Status = 'Draft',
            EffectiveDate = Date.today()
        );
        insert ord;

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        Test.startTest();

        System.enqueueJob(
            new OzonetelOrderRTOQueue(new List<Id>{ord.Id})
        );

        Test.stopTest();

        List<Integration_log__c> logs = [
            SELECT Id, Status__c
            FROM Integration_log__c
        ];

        System.debug(logs);
    }

    @isTest
    static void testFailedResponse(){

        Account acc = [
            SELECT Id
            FROM Account
            LIMIT 1
        ];

        Order ord = new Order(
            AccountId = acc.Id,
            Status = 'Draft',
            EffectiveDate = Date.today()
        );
        insert ord;

        Test.setMock(HttpCalloutMock.class, new FailedMock());

        Test.startTest();

        System.enqueueJob(
            new OzonetelOrderRTOQueue(new List<Id>{ord.Id})
        );

        Test.stopTest();

        List<Integration_log__c> logs = [
            SELECT Id, Status__c
            FROM Integration_log__c
        ];

        System.debug(logs);
    }

    @isTest
    static void testExceptionResponse(){

        Account acc = [
            SELECT Id
            FROM Account
            LIMIT 1
        ];

        Order ord = new Order(
            AccountId = acc.Id,
            Status = 'Draft',
            EffectiveDate = Date.today()
        );
        insert ord;

        Test.setMock(HttpCalloutMock.class, new ExceptionMock());

        Test.startTest();

        System.enqueueJob(
            new OzonetelOrderRTOQueue(new List<Id>{ord.Id})
        );

        Test.stopTest();

        List<Integration_log__c> logs = [
            SELECT Id, Status__c
            FROM Integration_log__c
        ];

        System.debug(logs);
    }

    public class SuccessMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {

            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"status":"success"}');

            return res;
        }
    }

    public class FailedMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {

            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('{"status":"failed"}');

            return res;
        }
    }

    public class ExceptionMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {
            throw new CalloutException('Test Exception');
        }
    }
}