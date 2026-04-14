@isTest
public class OzonetelLeadClosedLostQueueTest {

    static Lead createLead(Boolean withPhone) {
        Lead l = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company',
            Status = 'Closed Lost',
            PostalCode = '560068'
        );

        if(withPhone){
            l.Phone = '9035244424';
        }

        insert l;
        return l;
    }

    class WhatsAppMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"status":"success"}');
            return res;
        }
    }

    @isTest
    static void testQueueableWithPhone() {
        Lead l = createLead(true);

        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());

        Test.startTest();
        System.enqueueJob(new OzonetelLeadClosedLostQueue(new List<Id>{l.Id}));
        Test.stopTest();
    }

    @isTest
    static void testQueueableWithoutPhone() {
        Lead l = createLead(false);

        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());

        Test.startTest();
        System.enqueueJob(new OzonetelLeadClosedLostQueue(new List<Id>{l.Id}));
        Test.stopTest();
    }
}