@isTest
public class OzonetelMessageOnTD_ScheduledTest {

    @testSetup
    static void setupData() {
        
        City__c c = new City__c();
        c.Name = 'Bengaluru';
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

    static Test_Drive__c createTestDrive(Id leadId) {
        Test_Drive__c td = new Test_Drive__c(
            Name = 'TD Test',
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
    static void testQueueableExecution() {
        Lead l = createLead();
        Test_Drive__c td = createTestDrive(l.Id);

        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());

        Test.startTest();
        System.enqueueJob(new OzonetelMessageOnTD_Scheduled(new List<Id>{td.Id}));
        Test.stopTest();
    }
    
    @isTest
    static void testNoPhone_NoCallout() {
        Lead l = new Lead(
            LastName = 'No Phone',
            Company = 'Test',
            Status = 'New',
            PostalCode = '560068'
        );
        insert l;

        Test_Drive__c td = createTestDrive(l.Id);

        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());

        Test.startTest();
        System.enqueueJob(new OzonetelMessageOnTD_Scheduled(new List<Id>{td.Id}));
        Test.stopTest();
    }

    @isTest
    static void testMultipleQueueExecution() {
        Lead l = createLead();

        List<Test_Drive__c> tdList = new List<Test_Drive__c>();
        for(Integer i=0; i<3; i++){
            tdList.add(new Test_Drive__c(
                Name = 'TD ' + i,
                Lead__c = l.Id,
                Test_Ride_Date__c = System.now().addDays(1),
                Ride_Type__c = 'STR',
                Test_Drive_Status__c = 'Scheduled'
            ));
        }
        insert tdList;

        List<Id> tdIds = new List<Id>();
        for(Test_Drive__c td : tdList){
            tdIds.add(td.Id);
        }

        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());

        Test.startTest();
        System.enqueueJob(new OzonetelMessageOnTD_Scheduled(tdIds));
        Test.stopTest();
    }
}