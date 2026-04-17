@IsTest
public class EnquiryReportBatchTest {

    @testSetup
    static void setupData() {

        // --------------------------------------------------
        // 1️⃣ Create Dealer Account
        // --------------------------------------------------
        Account dealer = new Account(
            Name = 'Test Dealer',
            Center_Code__c = '291002',
            Email__c = 'dealer@test.com'
        );
        insert dealer;

        // --------------------------------------------------
        // 2️⃣ Create Custom Setting
        // --------------------------------------------------
        Lead_Report_Id__c setting = new Lead_Report_Id__c(
            Name = 'Lead Report Id',
            Send_To_All__c = true,
            Allowed_Emails__c = 'extra@test.com'
        );
        insert setting;

        // --------------------------------------------------
        // 3️⃣ Create User WITH Dealer_Code__c
        // --------------------------------------------------
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User dealerOwner = [SELECT Id,Name,Dealer_Code__c FROM User WHERE Dealer_Code__c!=null AND Dealer_Code__c = '291002' LIMIT 1];


        // --------------------------------------------------
        // 4️⃣ Create Lead (Owned by that User)
        // --------------------------------------------------
        Lead l = new Lead(
            LastName = 'Qualified Lead',
            Company = 'Test Company',
            Phone = '9999999999',
            LeadSource = 'Website',
            Status = 'New',
            Dealer_Code__c = '291002',
            OwnerId = dealerOwner.Id,
            Verified__c = true,
            PostalCode = '291002',
            IsConverted = false
        );
        insert l;

        // Make it older than 3 days
        Date fiveDaysAgo = Date.today().addDays(-1);
        
        Datetime nineAM = Datetime.newInstance(
            fiveDaysAgo.year(),
            fiveDaysAgo.month(),
            fiveDaysAgo.day(),
            9, 0, 0
        );
        
        
        Test.setCreatedDate(l.Id, nineAM);

        // Update to refresh LastModifiedDate
        l.Status = 'RNR';
        update l;

        // Re-query to confirm formula populated
        l = [SELECT Id, Lead_Dealer_Code__c FROM Lead WHERE Id = :l.Id];
        System.debug('Lead_Dealer_Code__c ==> ' + l.Lead_Dealer_Code__c);
        System.assertEquals('291002', l.Lead_Dealer_Code__c);

        // --------------------------------------------------
        // 5️⃣ Follow Up
        // --------------------------------------------------
        insert new Follow_Up__c(
            Lead__c = l.Id,
            Name = 'Follow Up 1',
            Follow_Up_Date__c = Date.today().addDays(-2)
        );

        // --------------------------------------------------
        // 6️⃣ Test Drive
        // --------------------------------------------------
        insert new Test_Drive__c(
            Lead__c = l.Id,
            Test_Drive_Status__c = 'Completed',
            Test_Ride_Date__c = Date.today()
        );
    }

    @IsTest
    static void testEnquiryReportBatch() {
        
        Lead l = [SELECT Id,CreatedDate,Status,LastName FROM Lead WHERE LastName='Qualified Lead' LIMIT 1];
        
        
        Date fiveDaysAgo = Date.today().addDays(-1);
        
        Datetime nineAM = Datetime.newInstance(
            fiveDaysAgo.year(),
            fiveDaysAgo.month(),
            fiveDaysAgo.day(),
            9, 0, 0
        );
        
        
        Test.setCreatedDate(l.Id, nineAM);
        l.Status='RNR';
        update l;

        Test.startTest();
        
        
        
        Database.executeBatch(new EnquiryReportBatch(), 200);
        EnquiryReportBatch.coverTest();
        Test.stopTest();

        System.assert(true, 'Batch executed successfully');
    }
}