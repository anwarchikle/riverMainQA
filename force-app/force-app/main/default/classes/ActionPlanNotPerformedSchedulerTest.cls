@isTest(seeAllData=true)
public class ActionPlanNotPerformedSchedulerTest {

    @isTest
    static void testActionPlanNotPerformedScheduler() {

        Account account1 = new Account(Name = 'Account1');
        insert account1;

        Contact contact1 = new Contact(
            FirstName = 'Test', 
            LastName = 'User', 
            AccountId = account1.Id, 
            Phone = '1234567890'
        );
        insert contact1;

        Product2 testProduct = new Product2(
            Name = 'Test Product',
            IsActive = true,
            ProductCode = 'RV-EW-1',
            HSN_Code__c = 'abcd',
            Type__c = 'Vehicle',
            Colour__c = 'Black'
        );
        insert testProduct;

        Id stdPrBk = Test.getStandardPricebookId();
        PricebookEntry testPricebookEntry = new PricebookEntry(
            Product2Id = testProduct.Id,
            Pricebook2Id = stdPrBk,
            UnitPrice = 100.0,
            IsActive = true
        );
        insert testPricebookEntry;

        Asset testAsset = new Asset(
            Name = 'Test Asset',
            AccountId = account1.Id,
            Product2Id = testProduct.Id
        );
        insert testAsset;

        VehicleDefinition testVD = new VehicleDefinition(
            Name = 'Test VehicleDefinition',
            ProductId = testProduct.Id
        );
        insert testVD;

        Software_Version__c testSV = new Software_Version__c(Name = 'Test Software Version');
        insert testSV;

        Vehicle vehicle1 = new Vehicle(
            CurrentOwnerId = account1.Id,
            Name = 'River Indie',
            AssetId = testAsset.Id,
            VehicleDefinitionId = testVD.Id,
            Software_Version__c = testSV.Id,
            Charger_PC_Number__c = 'abcd',
            VehicleIdentificationNumber = 'VIN12345',
            VehicleRegistrationNumber = 'KA01AB1234',
            EngineNumber = 'ENG12345'
        );
        insert vehicle1;

        ActionPlanTemplateVersion aptv = [
            SELECT Id, ActionPlanTemplateId, Status
            FROM ActionPlanTemplateVersion
            WHERE ActionPlanTemplate.TargetEntityType='Vehicle'
            LIMIT 1
        ];

        ActionPlanTemplate apt = [
            SELECT Id
            FROM ActionPlanTemplate
            WHERE Id = :aptv.ActionPlanTemplateId AND TargetEntityType ='Vehicle'
        ];

        Field_Fix__c fieldFix1 = new Field_Fix__c(Action_Plan_Template__c = apt.Id);
        insert fieldFix1;

        ActionPlan actionPlan1 = new ActionPlan(
            TargetId = vehicle1.Id,
            ActionPlanTemplateVersionId = aptv.Id,
            Name = 'Test Action Plan',
            ActionPlanType = 'Industries',
            StartDate = System.today(),
            To_be_Completed_in_JC__c = false,
            Field_Fix__r = fieldFix1
        );
        insert actionPlan1;

        account1.isPartner = true;
        update account1;

        Profile portalProfile = [
            SELECT Id 
            FROM Profile 
            WHERE Name = 'Sales Manager (Partner)' 
            LIMIT 1
        ];

        UserRole partnerRole = [
            SELECT Id 
            FROM UserRole 
            WHERE Name = 'River Mobility Private limited Indiranagar -Service Centre Partner User' 
            LIMIT 1
        ];

        Profile adminProfile = [SELECT Id FROM Profile WHERE Name='System Administrator' LIMIT 1];
        User adminUser = new User(
            Alias = 'admusr',
            Email = 'admusr' + System.currentTimeMillis() + '@example.com',
            Username = 'admusr' + System.currentTimeMillis() + '@example.com',
            LastName = 'Admin',
            ProfileId = adminProfile.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            IsActive = true
        );
        insert adminUser;

        System.runAs(adminUser) {
            User user1 = new User(
                Alias = 'user1',
                Email = 'tdt' + System.currentTimeMillis() + '@example.com',
                Username = 'tdt' + System.currentTimeMillis() + '@example.com',
                LastName = 'MR Bean',
                ProfileId = portalProfile.Id,
                ContactId = contact1.Id,
                UserRoleId = partnerRole.Id,
                ManagerId = adminUser.Id,
                IsActive = true,
                TimeZoneSidKey = 'America/Los_Angeles',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US'
            );
            insert user1;
        }

        Test.startTest();
        ActionPlanNotPerformedScheduler scheduler = new ActionPlanNotPerformedScheduler();
        Database.executeBatch(scheduler, 200);
        Test.stopTest();
    }
}