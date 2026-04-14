@isTest
public class VORReasonDurationHelperTest {
    @isTest
    static void testVORReasonDurationUpdate_AllPaths() {
        List<VOR__c> newList = new List<VOR__c>();
        Map<Id, VOR__c> oldMap = new Map<Id, VOR__c>();

        ProductRequest po = new ProductRequest(ShipmentType = 'VOR');
        insert po;

        // All reasons exactly as per helper class
        List<String> reasons = new List<String>{
            'Awaiting Diagnosis', // (note the typo must match your helper)
            'Awaiting Parts',
            'Insurance Stage 1',
            'Insurance Stage 2',
            'Awaiting Allotment',
            'Customer Approval',
            'Ready for Delivery',
            'Rework'
        };

        // Step 1: Create original VOR records
        for (String reason : reasons) {
            VOR__c vor = new VOR__c(
                VOR_Reason__c = reason,
                Reason_Entered_Date__c = System.now().addDays(-1),
                Purchase_Order__c = po.Id
            );
            newList.add(vor);
        }
        insert newList;

        // Step 2: Clone for oldMap and simulate new changes
        List<VOR__c> updatedList = new List<VOR__c>();
        for (VOR__c vor : newList) {
            VOR__c oldCopy = vor.clone(false, true, false, false);
            oldMap.put(vor.Id, oldCopy);

            vor.VOR_Reason__c = 'Changed Reason'; // Triggers reason update logic
            updatedList.add(vor);
        }

        // Step 3: Call helper
        Test.startTest();
        VORReasonDurationHelper.VORReasonDurationUpdate(updatedList, oldMap);
        Test.stopTest();

        // Step 4: Assert each duration field
        for (VOR__c vor : updatedList) {
            System.assertNotEquals(null, vor.Reason_Entered_Date__c);

            String oldReason = oldMap.get(vor.Id).VOR_Reason__c;
            /*if (oldReason == 'Awaiting Diagnosis') {
                System.assert(vor.Awaiting_Diagnosis_in_Days__c > 0);
            }*/
            if (oldReason == 'Awaiting Parts') {
                System.assert(vor.Awaiting_Parts_in_Days__c > 0);
            }
            if (oldReason == 'Insurance Stage 1') {
                System.assert(vor.Insurance_Stage_1_in_Days__c > 0);
            }
            if (oldReason == 'Insurance Stage 2') {
                System.assert(vor.Insurance_Stage_2_in_Days__c > 0);
            }
            if (oldReason == 'Awaiting Allotment') {
                System.assert(vor.Awaiting_Allotment_in_Days__c > 0);
            }
            if (oldReason == 'Customer Approval') {
                System.assert(vor.Customer_Approval_in_Days__c > 0);
            }
            if (oldReason == 'Ready for Delivery') {
                System.assert(vor.Ready_for_Delivery_in_Days__c > 0);
            }
            if (oldReason == 'Rework') {
                System.assert(vor.Rework_in_Days__c > 0);
            }
        }
    }
    
    
    @isTest
    static void testSendEmailBasedOnReasons() {
        
        Account serviceCenter = new Account(Name = 'Test Service Center');
        insert serviceCenter;
        
        WorkOrder jobCard = new WorkOrder(Status = 'New', Odometer_Reading__c = 60);
        insert jobCard;
        
        ProductRequest purchaseOrder = new ProductRequest();
        insert purchaseOrder;
        
        VOR__c vorRecord = new VOR__c(
            VOR_Reason__c = 'Awaiting Diagnosis',
            Job_Card__c = jobCard.Id,
            Service_Center__c = serviceCenter.Id,
            Purchase_Order__c = purchaseOrder.Id
        );
        insert vorRecord;
        
        User testUser = new User(
            Username = 'testuser@example44545.com',
            LastName = 'TestUser',
            Email = 'testuser@example.com',
            Alias = 'testuser',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1].Id, 
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'ISO-8859-1',
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;
        
        System.runAs(testUser) {
            // Create Groups (Setup objects)
            Group awaitingDiagnosisGroup = [SELECT Id FROM Group WHERE DeveloperName = 'VOR_Awaiting_Diagnosis_Grp' LIMIT 1];
            if (awaitingDiagnosisGroup == null) {
                awaitingDiagnosisGroup = new Group(DeveloperName = 'VOR_Awaiting_Diagnosis_Grp', Name = 'VOR Awaiting Diagnosis Group');
                insert awaitingDiagnosisGroup;
            }
            
            Group awaitingPartsGroup = [SELECT Id FROM Group WHERE DeveloperName = 'VOR_Awaiting_Parts_Grp' LIMIT 1];
            if (awaitingPartsGroup == null) {
                awaitingPartsGroup = new Group(DeveloperName = 'VOR_Awaiting_Parts_Grp', Name = 'VOR Awaiting Parts Group');
                insert awaitingPartsGroup;
            }
            
            User user1 = new User(
                Username = 'testuser1@example12.com',
                LastName = 'LastName1',
                Email = 'testuser1@example.com',
                Alias = 'tst1',
                ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'ISO-8859-1',
                LanguageLocaleKey = 'en_US'
            );
            insert user1;
            
            User user2 = new User(
                Username = 'testuser2@example343.com',
                LastName = 'LastName2',
                Email = 'testuser2@example.com',
                Alias = 'tst2',
                ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id, 
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'ISO-8859-1',
                LanguageLocaleKey = 'en_US'
            );
            insert user2;
            
            GroupMember gm1 = new GroupMember(GroupId = awaitingDiagnosisGroup.Id, UserOrGroupId = user1.Id);
            insert gm1;
            
            GroupMember gm2 = new GroupMember(GroupId = awaitingPartsGroup.Id, UserOrGroupId = user2.Id);
            insert gm2;
        }
        
        VOR__c updatedVOR = [SELECT Id, VOR_Reason__c FROM VOR__c WHERE Id = :vorRecord.Id];
        updatedVOR.VOR_Reason__c = 'Awaiting Parts';
        update updatedVOR;
        
        Test.startTest();
        Map<Id, VOR__c> oldMapRecords = new Map<Id, VOR__c>();
        oldMapRecords.put(vorRecord.Id, vorRecord);
        VORReasonDurationHelper.SendEmailBasedOnReasons(new List<VOR__c>{updatedVOR}, oldMapRecords);
        Test.stopTest();
    }



}