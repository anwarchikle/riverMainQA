@isTest
public class OzonetelSendWhatsaapMsgTest {
    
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
    
    static Test_Drive__c createTestDrive(Id leadId, String status, String rideType) {
        Test_Drive__c td = new Test_Drive__c(
            Name = 'TD',
            Lead__c = leadId,
            Test_Ride_Date__c = System.now().addDays(1),
            Ride_Type__c = rideType,
            Test_Drive_Status__c = status
        );
        insert td;
        return td;
    }
    
    static Follow_Up__c createFollowUp(Id leadId, String type) {
        Follow_Up__c fu = new Follow_Up__c(
            Name = 'FU',
            Lead__c = leadId,
            FollowUpType__c = type,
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
    static void testSendOzonetelMsgOnTestCreation() {
        Lead l = createLead(true);
        Test_Drive__c td = createTestDrive(l.Id, 'Scheduled', 'STR');
        
        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());
        
        Test.startTest();
        OzonetelSendWhatsaapMsg.sendOzonetelMsgOnTestCreation(new List<Test_Drive__c>{td});
        Test.stopTest();
    }
    
    @isTest
    static void testSendOzonetelMsgOnFollowUpType_IVR() {
        Lead l = createLead(true);
        Follow_Up__c fu = createFollowUp(l.Id, 'IVR');
        
        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());
        
        Test.startTest();
        OzonetelSendWhatsaapMsg.sendOzonetelMsgOnFollowUpType_IVR(new List<Follow_Up__c>{fu});
        Test.stopTest();
    }
    
    @isTest
    static void testSendClosedLostMsg() {
        Lead l = createLead(true);
        
        Map<Id, Lead> oldMap = new Map<Id, Lead>{
            l.Id => new Lead(Id = l.Id, Status = 'New')
                };
                    
                    l.Status = 'Close lost';
        l.Lost_Reason__c = 'Lost in IVR';
        update l;
        
        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());
        
        Test.startTest();
        OzonetelSendWhatsaapMsg.sendClosedLostMsg(new List<Lead>{l}, oldMap);
        Test.stopTest();
    }
    
    @isTest
    static void testSendWhatsaapMsgIfCustomerCouldNotConnectWithAgent() {
        Lead l = createLead(true);
        Follow_Up__c fu = createFollowUp(l.Id, 'CNC');
        
        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());
        
        Test.startTest();
        OzonetelSendWhatsaapMsg.sendWhatsaapMsgIfCustomerCouldNotConnectWithAgent(new List<Follow_Up__c>{fu});
        Test.stopTest();
    }
    
    @isTest
    static void testSendOzonetelMsgOnRideTypeToHTR() {
        WhatsappIntegration__c mockIntegration = new WhatsappIntegration__c(
            Name = 'WhatsApp API',
            API_Endpoint__c = 'https://api.whatsapp.com/send',
            API_Key__c = 'mock-api-key'
            //test_ride_done__c='anything.jpg'
        );
        insert mockIntegration;
        
        Lead l = createLead(true);
        Test_Drive__c td = createTestDrive(l.Id, 'Scheduled', 'STR');
        
        Map<Id, Test_Drive__c> oldMap = new Map<Id, Test_Drive__c>{
            td.Id => new Test_Drive__c(Id = td.Id, Ride_Type__c = 'STR')
                };
                    
                    td.Ride_Type__c = 'HTR';
        update td;
        
        Test.setMock(HttpCalloutMock.class, new WhatsAppMock());
        
        Test.startTest();
        OzonetelSendWhatsaapMsg.sendOzonetelMsgOnRideTypeToHTR(new List<Test_Drive__c>{td}, oldMap);
        Test.stopTest();
    }
}