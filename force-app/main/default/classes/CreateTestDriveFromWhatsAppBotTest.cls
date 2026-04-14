@isTest
public class CreateTestDriveFromWhatsAppBotTest {

    @testSetup
    static void setupData() {
        City__c c = new City__c();
        c.Name = 'Bengaluru';
        insert c;
        
        Pin_Code__c pc = new Pin_Code__c(
            Area_Pincode__c = '560068',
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
    }

    static Lead getLead() {
        return [SELECT Id, Phone FROM Lead LIMIT 1];
    }

    @isTest
    static void testMissingPhone() {
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf('{}');
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        CreateTestDriveFromWhatsAppBot.createTestDrive();
    }

    @isTest
    static void testLeadNotFound() {
        Map<String, Object> payload = new Map<String, Object>{
            'phone' => '8888888888'
        };

        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        CreateTestDriveFromWhatsAppBot.createTestDrive();

    }

    @isTest
    static void testTestDriveBefore2PM() {
        Lead l = getLead();

        Map<String, Object> testDrive = new Map<String, Object>{
            'qualified_by' => 'Inside Sales',
            'test_drive_date' => '2026-04-01T10:00:00Z'
        };

        Map<String, Object> payload = new Map<String, Object>{
            'phone' => l.Phone,
            'test_drive' => testDrive
        };

        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        CreateTestDriveFromWhatsAppBot.createTestDrive();
        Test.stopTest();

    }
    
    @isTest
    static void testTestDriveAfter2PM() {
        Lead l = getLead();

        Map<String, Object> testDrive = new Map<String, Object>{
            'qualified_by' => 'Inside Sales',
            'test_drive_date' => '2026-04-01T16:00:00Z'
        };

        Map<String, Object> payload = new Map<String, Object>{
            'phone' => l.Phone,
            'test_drive' => testDrive
        };

        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        CreateTestDriveFromWhatsAppBot.createTestDrive();
        Test.stopTest();
    }

    @isTest
    static void testInvalidQualifiedBy() {
        Lead l = getLead();

        Map<String, Object> testDrive = new Map<String, Object>{
            'qualified_by' => 'Inside Sales',
            'test_drive_date' => '2026-04-01T10:00:00Z'
        };

        Map<String, Object> payload = new Map<String, Object>{
            'phone' => l.Phone,
            'test_drive' => testDrive
        };

        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        CreateTestDriveFromWhatsAppBot.createTestDrive();
    }

    @isTest
    static void testConvertedLeadIgnored() {
        Lead l = getLead();
        update l;

        Map<String, Object> payload = new Map<String, Object>{
            'phone' => l.Phone
        };

        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();

        CreateTestDriveFromWhatsAppBot.createTestDrive();
    }
}