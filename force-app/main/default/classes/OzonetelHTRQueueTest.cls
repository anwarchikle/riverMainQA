@isTest
public class OzonetelHTRQueueTest {

    static Lead createLead(Boolean withPhone) {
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
        return l;
    }

    static Test_Drive__c createTestDrive(Id leadId) {
        Test_Drive__c td = new Test_Drive__c(
            Name = 'Test TD',
            Lead__c = leadId,
            Test_Ride_Date__c = System.now().addDays(1),
            Ride_Type__c = 'STR',
            Test_Drive_Status__c = 'Scheduled'
        );
        insert td;
        return td;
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
        Test_Drive__c td = createTestDrive(l.Id);

        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());

        Test.startTest();
        System.enqueueJob(new OzonetelHTRQueue(new List<Id>{td.Id}));
        Test.stopTest();
    }

    @isTest
    static void testWithoutPhone() {
        Lead l = createLead(false);
        Test_Drive__c td = createTestDrive(l.Id);

        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());

        Test.startTest();
        System.enqueueJob(new OzonetelHTRQueue(new List<Id>{td.Id}));
        Test.stopTest();
    }
}