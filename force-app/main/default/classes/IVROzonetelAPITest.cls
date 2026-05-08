@isTest(seeAlldata=true)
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
    
    @isTest
    static void testMissingLeadId() {
        
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf('{}');
        req.httpMethod = 'POST';
        
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        IVROzonetelAPI.processOzonetelIVR();
    }
    
    @isTest
    static void testMissingIsLost() {
        
        RestRequest req = new RestRequest();
        
        req.requestBody = Blob.valueOf(
            '{"leadId":"9035244424","dailClicked":"1"}'
        );
        
        req.httpMethod = 'POST';
        
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        IVROzonetelAPI.processOzonetelIVR();
    }
    
    @isTest
    static void testMissingDialClicked() {
        
        RestRequest req = new RestRequest();
        
        req.requestBody = Blob.valueOf(
            '{"leadId":"9035244424","is_lost":false}'
        );
        
        req.httpMethod = 'POST';
        
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        IVROzonetelAPI.processOzonetelIVR();
    }
    
    @isTest
    static void testLeadNotFound() {
        
        Map<String, Object> payload = new Map<String, Object>{
            'leadId' => '9999999999',
                'is_lost' => false,
                'dailClicked' => '0'
                };
                    
                    RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        IVROzonetelAPI.processOzonetelIVR();
    }
    
    @isTest
    static void testMissingPostalCode() {
        
        Lead l = createTestLead();
        
        Map<String,Object> td = new Map<String,Object>{
            'test_drive_date' => '2026-04-01T10:00:00Z',
                'qualified_by' => 'Inside Sales'
                };
                    
                    Map<String,Object> payload = new Map<String,Object>{
                        'leadId' => l.Phone,
                            'is_lost' => false,
                            'dailClicked' => '1',
                            'test_drive' => td
                            };
                                
                                RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        req.httpMethod = 'POST';
        
        RestContext.request = req;
        RestContext.response = new RestResponse();
        
        IVROzonetelAPI.processOzonetelIVR();
    }
    
    @isTest
    static void testInvalidQualifiedBy() {
        
        Lead l = createTestLead();
        
        Map<String,Object> td = new Map<String,Object>{
            'postal_Code' => '560001',
                'test_drive_date' => '2026-04-01T10:00:00Z',
                'qualified_by' => 'INVALID'
                };
                    
                    Map<String,Object> payload = new Map<String,Object>{
                        'leadId' => l.Phone,
                            'is_lost' => false,
                            'dailClicked' => '1',
                            'test_drive' => td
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
                        'leadId' => l.Phone,
                            'is_lost' => false,
                            'test_drive' => testDrive,
                            'dailClicked' => '1'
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
    static void testTestDriveSuccessAfter2PM() {
        
        Lead l = createTestLead();
        
        Map<String, Object> testDrive = new Map<String, Object>{
            'postal_Code' => '560008',
                'test_drive_date' => '2026-04-01T15:00:00Z',
                'qualified_by' => 'Inside Sales'
                };
                    
                    Map<String, Object> payload = new Map<String, Object>{
                        'leadId' => l.Phone,
                            'is_lost' => false,
                            'test_drive' => testDrive,
                            'dailClicked' => '2'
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
    static void testFollowUpIVR() {
        
        Lead l = createTestLead();
        
        Map<String, Object> followUp = new Map<String, Object>{
            'followup_date' => '2026-04-01T10:00:00Z',
                'followup_type' => 'IVR'
                };
                    
                    Map<String, Object> payload = new Map<String, Object>{
                        'leadId' => l.Phone,
                            'is_lost' => false,
                            'follow_up' => followUp,
                            'dailClicked' => '3'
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
    static void testFollowUpIVRFailed() {
        
        Lead l = createTestLead();
        
        
        Map<String, Object> followUp = new Map<String, Object>{
            'followup_date' => '2026-04-01T10:00:00Z',
                'followup_type' => 'IVR Failed'
                };
                    
                    Map<String, Object> payload = new Map<String, Object>{
                        'leadId' => l.Phone,
                            'is_lost' => false,
                            'follow_up' => followUp,
                            'dailClicked' => '4'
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
    static void testFollowUpCNC() {
        
        Lead l = createTestLead();
        
        
        Map<String, Object> followUp = new Map<String, Object>{
            'followup_date' => '2026-04-01T10:00:00Z',
                'followup_type' => 'CNC',
                'agent_id' => 'Agent456'
                };
                    
                    Map<String, Object> payload = new Map<String, Object>{
                        'leadId' => l.Phone,
                            'is_lost' => false,
                            'follow_up' => followUp,
                            'dailClicked' => '5'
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
    static void testFollowUpCNC1() {
        
        Lead l = createTestLead();
        
        
        Map<String, Object> followUp = new Map<String, Object>{
            'followup_date' => '2026-04-01T10:00:00Z',
                'followup_type' => 'CNC',
                'agent_id' => 'Agent'
                };
                    
                    Map<String, Object> payload = new Map<String, Object>{
                        'leadId' => l.Phone,
                            'is_lost' => false,
                            'follow_up' => followUp,
                            'dailClicked' => '5'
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
    static void testLostScenario() {
        
        Lead l = createTestLead();
        
        Map<String,Object> payload = new Map<String,Object>{
            'leadId' => l.Phone,
                'is_lost' => true,
                'dailClicked' => '9'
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
}