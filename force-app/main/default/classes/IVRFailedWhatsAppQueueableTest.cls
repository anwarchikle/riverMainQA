@isTest
public class IVRFailedWhatsAppQueueableTest {

    @isTest
    static void testQueueableExecution() {

        City__c c = new City__c(
            Name = 'Bengaluru'
        );
        insert c;
        
        Pin_Code__c pc = new Pin_Code__c(
            Area_Pincode__c = '560068',
            Store_Location__c = 'https://maps.google.com/test',
            city__c = c.Id
        );
        insert pc;
        
         Lead l = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company',
            Status = 'New',
            PostalCode = '560068',
            Phone = '9035244424'
        );
        insert l;

        Test.setMock(HttpCalloutMock.class, new MockWhatsAppResponse());

        Test.startTest();
        System.enqueueJob(new IVRFailedWhatsAppQueueable(new List<Id>{l.Id}));
        Test.stopTest();
    }


    class MockWhatsAppResponse implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"status":"success"}');
            res.setStatusCode(200);
            return res;
        }
    }
}