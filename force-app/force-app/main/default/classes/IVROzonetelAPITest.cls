@isTest
public class IVROzonetelAPITest {

    static Lead createTestLead() {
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

    static Group setupQueue() {
        Group g = new Group(
            Name = 'Head_Quarter',
            Type = 'Queue'
        );
        insert g;
        return g;
    }

    @isTest
    static void testMissingLeadId() {
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf('{}');
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        IVROzonetelAPI.processOzonetelIVR();

        System.assertEquals(400, RestContext.response.statusCode);
    }

    @isTest
    static void testLeadNotFound() {
        Lead l = createTestLead();
        
        Map<String, Object> payload = new Map<String, Object>{
            'leadId' => l.Id,
            'is_lost' => false
        };

        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        IVROzonetelAPI.processOzonetelIVR();
    }

    @isTest
    static void testTestDriveSuccess() {
        Lead l = createTestLead();

        Map<String, Object> testDrive = new Map<String, Object>{
            'postal_Code' => '560008',
            'test_drive_date' => '2026-04-01T10:00:00Z',
            'qualified_by' => 'Inside Sales'
        };

        Map<String, Object> payload = new Map<String, Object>{
            'leadId' => l.Id,
            'is_lost' => false,
            'test_drive' => testDrive
        };

        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        IVROzonetelAPI.processOzonetelIVR();
        Test.stopTest();
        List<Test_Drive__c> td = [SELECT Id FROM Test_Drive__c WHERE Lead__c = :l.Id];
        
    }
    
    @isTest
    static void testTestDriveSuccessAfter2PM() {
        Lead l = createTestLead();

        Map<String, Object> testDrive = new Map<String, Object>{
            'postal_Code' => '560008',
            'test_drive_date' => '2026-04-01T15:00:00Z',
            'qualified_by' => 'Inside Sales'
        };

        Map<String, Object> payload = new Map<String, Object>{
            'leadId' => l.Id,
            'is_lost' => false,
            'test_drive' => testDrive
        };

        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        IVROzonetelAPI.processOzonetelIVR();
        Test.stopTest();
        List<Test_Drive__c> td = [SELECT Id FROM Test_Drive__c WHERE Lead__c = :l.Id];
        
    }

    @isTest
    static void testFollowUpIVR() {
        Lead l = createTestLead();
        system.debug('l--------->' + l);
        //Group grp = setupQueue();
        //System.debug('grp===>'+grp);

        Map<String, Object> followUp = new Map<String, Object>{
            'followup_date' => '2026-04-01T10:00:00Z',
            'followup_type' => 'IVR'
        };

        Map<String, Object> payload = new Map<String, Object>{
            'leadId' => l.Id,
            'is_lost' => false,
            'follow_up' => followUp
        };
        System.debug('Payload Req ===>'+JSON.serializePretty(payload));    

        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        IVROzonetelAPI.processOzonetelIVR();
        Test.stopTest();

        List<Follow_Up__c> f = [SELECT Id FROM Follow_Up__c WHERE Lead__c = :l.Id];
    }

    @isTest
    static void testFollowUpIVRFailed() {
        Lead l = createTestLead();
        //setupQueue();

        Map<String, Object> followUp = new Map<String, Object>{
            'followup_date' => '2026-04-01T10:00:00Z',
            'followup_type' => 'IVR Failed'
        };

        Map<String, Object> payload = new Map<String, Object>{
            'leadId' => l.Id,
            'is_lost' => false,
            'follow_up' => followUp
        };

        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        IVROzonetelAPI.processOzonetelIVR();
        Test.stopTest();
    }

    @isTest
    static void testFollowUpCNC_UserNotFound() {
        Lead l = createTestLead();
        
        Ozonetel_Lead_Creation_Details__c mockIntegration = new Ozonetel_Lead_Creation_Details__c(
            Base_URL__c = 'WhatsApp API',
            User_Name__c = 'https://api.whatsapp.com/send',
            API_Key__c = 'mock-api-key',
            Campaign_Name__c = 'IVR-1234567',
            Name = 'Ozonetel Details'
        );
        insert mockIntegration;
        
        Profile p = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User u = new User(
            ProfileId = p.Id,
            LastName = 'Testing',
            Email = 'test' + DateTime.now().getTime() + '@test.com',
            Username = 'test' + DateTime.now().getTime() + '@test.com',
            Alias = 'tuser', TimeZoneSidKey = 'GMT', LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US',
            Ozonetel_Agent_Id__c = '12345'
        );
        insert u;

        Map<String, Object> followUp = new Map<String, Object>{
            'followup_date' => '2026-04-01T10:00:00Z',
            'followup_type' => 'CNC',
            'agent_id' => '12345'
        };

        Map<String, Object> payload = new Map<String, Object>{
            'leadId' => l.Id,
            'is_lost' => false,
            'follow_up' => followUp
        };

        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        IVROzonetelAPI.processOzonetelIVR();
    }

    @isTest
    static void testMarkLost() {
        Lead l = createTestLead();

        Map<String, Object> payload = new Map<String, Object>{
            'leadId' => l.Id,
            'is_lost' => true
        };

        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        IVROzonetelAPI.processOzonetelIVR();
        Test.stopTest();

        Lead updatedLead = [SELECT Status, Lost_Reason__c FROM Lead WHERE Id = :l.Id];
    }
}