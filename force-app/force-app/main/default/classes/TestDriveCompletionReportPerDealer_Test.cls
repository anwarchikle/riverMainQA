@IsTest
public class TestDriveCompletionReportPerDealer_Test {
    @IsTest
    static void testCompletedTestDriveBatch() {
        
        Account a1 = new Account(Name='Test',Type='Dealer',Store_Name__c='JP Nagar',Center_Code__c='291002',Email__c='test@example.com');
        insert a1;
        
        Lead l1 = new Lead(
            LastName = 'Lead One',
            Company = 'Test Company',
            Status = 'Open',
            LeadSource = 'Web',
            Stores_Name__c = 'JP Nagar',
            PostalCode='123455'
        );

        Lead l2 = new Lead(
            LastName = 'Lead Two',
            Company = 'Test Company',
            Status = 'Closed',
            LeadSource = 'Walkin',
            Stores_Name__c = 'JP Nagar',
             PostalCode='123456'
        );

        insert new List<Lead>{ l1, l2 };

        DateTime yesterday = DateTime.now().addDays(-1);
        Date yest = Date.Today().addDays(-1);

        Test_Drive__c td1 = new Test_Drive__c(
            Lead__c = l1.Id,
            Test_Drive_Status__c = 'Completed',
            Test_Ride_Date__c = yesterday,
            Test_Drive_Completed_Date__c = yest
            
        );

        Test_Drive__c td2 = new Test_Drive__c(
            Lead__c = l2.Id,
            Test_Drive_Status__c = 'Completed',
            Test_Ride_Date__c = yesterday,
            Test_Drive_Completed_Date__c = yest
        );

        insert new List<Test_Drive__c>{ td1, td2 };

        Test.startTest();
            TestDriveCompletionReportPerDealer batch = new TestDriveCompletionReportPerDealer();
            Database.executeBatch(batch, 200);
        Test.stopTest();
        
    }

}