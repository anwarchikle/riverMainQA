@isTest
public class OzonetelMessageOnFollowUp_IVRTest {

    @testSetup
    static void setupData() {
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
    }

    static Lead createLead() {
        Lead l = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company',
            Status = 'New',
            PostalCode = '560068',
            Phone = '9035244424'
        );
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
    static void testQueueableExecution() {
        Lead l = createLead();
        Follow_Up__c fu = createFollowUp(l.Id);

        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());

        Test.startTest();
        System.enqueueJob(new OzonetelMessageOnFollowUp_IVR(new List<Id>{fu.Id}));
        Test.stopTest();
    }

    @isTest
    static void testNoPhone_NoCallout() {
        Lead l = new Lead(
            LastName = 'No Phone',
            Company = 'Test Company',
            Status = 'New',
            PostalCode = '560068'
        );
        insert l;

        Follow_Up__c fu = createFollowUp(l.Id);

        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());

        Test.startTest();
        System.enqueueJob(new OzonetelMessageOnFollowUp_IVR(new List<Id>{fu.Id}));
        Test.stopTest();
    }

}