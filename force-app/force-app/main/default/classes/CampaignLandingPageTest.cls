@isTest
public class CampaignLandingPageTest {

    @isTest
    static void testCreateNewLead() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();

        req.requestUri = '/services/apexrest/CampaignLandingPage';
        req.httpMethod = 'POST';

        Map<String, Object> payload = new Map<String, Object>{
            'FullName' => 'Test User',
            'Company' => 'Test Company',
            'Email' => 'testuser@example.com',
            'Phone' => '9999999999',
            'City' => 'Bangalore',
            'PostalCode' => '560008',
            'utm_source' => 'Google',
            'utm_medium' => 'CPC',
            'utm_campaign' => 'Summer Campaign'
        };

        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        String response = CampaignLandingPage.createLeadFromWebsite();
        Test.stopTest();
    }

    @isTest
    static void testDuplicateLeadUpdate() {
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
            Phone = '8888888888'
        );
        
		insert l;
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();

        req.requestUri = '/services/apexrest/CampaignLandingPage';
        req.httpMethod = 'POST';

        Map<String, Object> payload = new Map<String, Object>{
            'FullName' => 'Updated Name',
            'Company' => 'Updated Company',
            'Email' => 'updated@example.com',
            'Phone' => '8888888888',
            'City' => 'Mumbai',
            'PostalCode' => '400001',
            'utm_source' => 'Facebook',
            'utm_medium' => 'Ads',
            'utm_campaign' => 'Winter Campaign'
        };

        req.requestBody = Blob.valueOf(JSON.serialize(payload));
        RestContext.request = req;
        RestContext.response = res;

        Test.startTest();
        String response = CampaignLandingPage.createLeadFromWebsite();
        Test.stopTest();
    }
}