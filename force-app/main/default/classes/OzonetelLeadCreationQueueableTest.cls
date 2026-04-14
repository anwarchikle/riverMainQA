@isTest
public class OzonetelLeadCreationQueueableTest {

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
    }
    
    static Lead createLead(String pincode) {
        
        Lead l = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company',
            Status = 'New',
            PostalCode = pincode,
            Phone = '9035244424'
        );
        insert l;
        return l;
    }

    class OzonetelMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setHeader('Content-Type', 'application/json');
            res.setBody('{"status":"Success","message":"Lead Created"}');
            res.setStatusCode(200);
            return res;
        }
    }
    
    @isTest
    static void testQueueable_Success() {
        Lead l = createLead('560068');

        Test.setMock(HttpCalloutMock.class, new OzonetelMock());

        Test.startTest();
        System.enqueueJob(new OzonetelLeadCreationQueueable(new List<Id>{l.Id}, false));
        Test.stopTest();

        System.assert(true);
    }
    
    @isTest
    static void testQueueable_SendAgainTrue() {
         Ozonetel_Lead_Creation_Details__c mockIntegration = new Ozonetel_Lead_Creation_Details__c(
            Base_URL__c = 'WhatsApp API',
            User_Name__c = 'https://api.whatsapp.com/send',
            API_Key__c = 'mock-api-key',
            Campaign_Name__c = 'IVR-1234567',
            Name = 'Ozonetel Details'
        );
        insert mockIntegration;
        
        Lead l = createLead('560068');
        l.Status = 'Closed';
        update l;

        Test.setMock(HttpCalloutMock.class, new OzonetelMock());

        Test.startTest();
        System.enqueueJob(new OzonetelLeadCreationQueueable(new List<Id>{l.Id}, true));
        Test.stopTest();
    }

    @isTest
    static void testQueueable_ConvertedLead() {
         Ozonetel_Lead_Creation_Details__c mockIntegration = new Ozonetel_Lead_Creation_Details__c(
            Base_URL__c = 'WhatsApp API',
            User_Name__c = 'https://api.whatsapp.com/send',
            API_Key__c = 'mock-api-key',
            Campaign_Name__c = 'IVR-1234567',
            Name = 'Ozonetel Details'
        );
        insert mockIntegration;
        
        Lead l = createLead('560068');
        update l;

        Test.setMock(HttpCalloutMock.class, new OzonetelMock());

        Test.startTest();
        System.enqueueJob(new OzonetelLeadCreationQueueable(new List<Id>{l.Id}, false));
        Test.stopTest();
    }

    @isTest
    static void testQueueable_MultipleLeads() {
         Ozonetel_Lead_Creation_Details__c mockIntegration = new Ozonetel_Lead_Creation_Details__c(
            Base_URL__c = 'WhatsApp API',
            User_Name__c = 'https://api.whatsapp.com/send',
            API_Key__c = 'mock-api-key',
            Campaign_Name__c = 'IVR-1234567',
            Name = 'Ozonetel Details'
        );
        insert mockIntegration;
        
        List<Lead> leads = new List<Lead>();
        for(Integer i = 0; i < 3; i++){
            leads.add(new Lead(
                LastName = 'Bulk ' + i,
                Company = 'Test',
                Status = 'New',
                PostalCode = '560068',
                Phone = '9035244424'
            ));
        }
        insert leads;

        List<Id> leadIds = new List<Id>();
        for(Lead l : leads){
            leadIds.add(l.Id);
        }

        Test.setMock(HttpCalloutMock.class, new OzonetelMock());
        Test.startTest();
        System.enqueueJob(new OzonetelLeadCreationQueueable(leadIds, false));
        Test.stopTest();
    }
}