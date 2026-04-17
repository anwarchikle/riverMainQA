@IsTest
public class CompletedTestDriveBatchTest {

    @IsTest
    static void testCompletedTestDriveBatch() {

        // ---------------------------
        // 1. Create Org Wide Email
        // ---------------------------

        // ---------------------------
        // 2. Create Lead
        // ---------------------------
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

        // ---------------------------
        // 3. Create Test Drives
        // ---------------------------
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

        // ---------------------------
        // 4. Execute Batch
        // ---------------------------
        Test.startTest();
            CompletedTestDriveBatch batch = new CompletedTestDriveBatch();
            Database.executeBatch(batch, 200);
        Test.stopTest();

        // ---------------------------
        // 5. Assertions
        // ---------------------------
        // Email should be sent
        
    }
}