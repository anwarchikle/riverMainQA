@isTest
public class OzonetelMessageOnFollowUp_CNCTest {

    static Lead createLead(Boolean withPhone) {
        Lead l = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company',
            Status = 'New',
            PostalCode = '560068'
        );
        if(withPhone){
            l.Phone = '9035244424';
        }
        insert l;
        return l;
    }

    static Follow_Up__c createFollowUp(Id leadId) {
        Follow_Up__c fu = new Follow_Up__c(
            Name = 'Test FollowUp',
            Lead__c = leadId,
            Follow_Up_Date__c = System.now().addDays(1)
        );
        insert fu;
        return fu;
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
    static void testWithPhone() {
        Lead l = createLead(true);
        Follow_Up__c fu = createFollowUp(l.Id);

        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());

        Test.startTest();
        System.enqueueJob(new OzonetelMessageOnFollowUp_CNC(new List<Id>{fu.Id}));
        Test.stopTest();
    }

    @isTest
    static void testWithoutPhone() {
        Lead l = createLead(false);
        Follow_Up__c fu = createFollowUp(l.Id);

        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());

        Test.startTest();
        System.enqueueJob(new OzonetelMessageOnFollowUp_CNC(new List<Id>{fu.Id}));
        Test.stopTest();
    }
}