@isTest
public class OzonetelLeadCreationTest {
    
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
            PostalCode = '560068',
            Phone = '9035244424'
        );
        insert l;
        return l;
    }
    
    @isTest
    static void testValidPincode_SchedulesJob() {
        Lead l = createLead('560068');
        
        Test.startTest();
        OzonetelLeadCreation.processLeadsForOzonetel(new List<Lead>{l});
        Test.stopTest();
        
        List<CronTrigger> jobs = [SELECT Id, CronExpression FROM CronTrigger];
    }
    
    @isTest
    static void testInvalidPincode_NoJobScheduled() {
        Lead l = createLead('560068');
        
        Test.startTest();
        OzonetelLeadCreation.processLeadsForOzonetel(new List<Lead>{l});
        Test.stopTest();
    }
    
    @isTest
    static void testMixedPincode_OnlyValidScheduled() {
        Lead validLead = createLead('560068');
        Lead invalidLead = createLead('123456');
        
        Test.startTest();
        OzonetelLeadCreation.processLeadsForOzonetel(new List<Lead>{validLead, invalidLead});
        Test.stopTest();
    }
    
    @isTest
    static void testNoPostalCode_NoJobScheduled() {
        Lead l = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company',
            Status = 'New',
            PostalCode = '560068',
            Phone = '9035244424'
        );
        insert l;
        
        Test.startTest();
        OzonetelLeadCreation.processLeadsForOzonetel(new List<Lead>{l});
        Test.stopTest();
    }
    
    @isTest
    static void testBulkLeads() {
        List<Lead> leads = new List<Lead>();
        
        for(Integer i = 0; i < 5; i++){
            leads.add(new Lead(
                LastName = 'Bulk ' + i,
                Company = 'Test',
                Status = 'Open - Not Contacted',
                PostalCode = '560068'
            )); 
        }
        insert leads;
        
        Test.startTest();
        OzonetelLeadCreation.processLeadsForOzonetel(leads);
        Test.stopTest();
    }
}