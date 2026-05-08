@isTest
private class AllVehiclesControllerTest {

    @testSetup
    static void setupData() {

        UserRole role = new UserRole(Name = 'Test Role');
        insert role;

        Profile stdProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User tempUser = new User(
            FirstName = 'Temp',
            LastName = 'User',
            Alias = 'tusr',
            Email = 'tempuser@test.com',
            Username = 'tempuser' + System.currentTimeMillis() + '@test.com',
            ProfileId = stdProfile.Id,
            TimeZoneSidKey = 'GMT',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            UserRoleId = role.Id,
            IsActive = true
        );
        insert tempUser;

        System.runAs(tempUser) {

            Account dealer = new Account(Name = 'Dealer Account', Type = 'Dealer', Center_Code__c = '345678');
            insert dealer;

            Account serviceCenter = new Account(Name = 'Service Center Account', Type = 'Service Center', Center_Code__c = '456789');
            insert serviceCenter;

            Contact dealerContact = new Contact(
                LastName = 'Dealer Contact',
                AccountId = dealer.Id,
                Phone = '9999999999'
            );
            insert dealerContact;

            Contact scContact = new Contact(
                LastName = 'SC Contact',
                AccountId = serviceCenter.Id,
                Phone = '9999999998'
            );
            insert scContact;

            Product2 testProduct = new Product2(
                Name = 'Test Product',
                IsActive = true,
                ProductCode = 'LTIPK-001',
                HSN_Code__c = 'qw12',
                Type__c = 'Vehicle'
            );
            insert testProduct;

            PricebookEntry pbe = new PricebookEntry(
                Product2Id = testProduct.Id,
                Pricebook2Id = Test.getStandardPricebookId(),
                UnitPrice = 100,
                IsActive = true
            );
            insert pbe;

            VehicleDefinition testVD = new VehicleDefinition(
                Name = 'Test VehicleDefinition',
                ProductId = testProduct.Id
            );
            insert testVD;

            Software_Version__c testSV = new Software_Version__c(Name = 'Test Software Version');
            insert testSV;

            List<Vehicle> vehicles = new List<Vehicle>();

            for(Integer i = 0; i < 5; i++){
                Asset a = new Asset(
                    Name = 'Asset ' + i,
                    AccountId = dealer.Id,
                    Product2Id = testProduct.Id
                );
                insert a;

                vehicles.add(new Vehicle(
                    Name = 'Vehicle ' + i,
                    Account__c = dealer.Id,
                    Dealer__c = dealer.Id,
                    AssetId = a.Id,
                    VehicleDefinitionId = testVD.Id,
                    VehicleIdentificationNumber = 'VIN' + i,
                    VehicleRegistrationNumber = 'REG' + i,
                    Software_Version__c = testSV.Id,
                    Charger_PC_Number__c = 'abcd' + i,
                    PDI_Status_Pass__c = true,
                    Status = 'Sold to Customer',
                    Purchased_Date__c = Date.today()
                ));
            }
            insert vehicles;

            List<AssetMilestone> milestones = new List<AssetMilestone>();
            for(Integer i = 0; i < 2; i++){
                milestones.add(new AssetMilestone(
                    AssetId = vehicles[i].AssetId,
                    VehicleId = vehicles[i].Id,
                    Name = 'Sold Vehicle',
                    UsageType = 'Automotive',
                    MilestoneDate = System.today(),
                    MilestoneType = 'Order Received',
                    Stage = 'Tentative'
                ));
            }
            insert milestones;
        }
    }

    private static User createPartnerUser(Id contactId, String aliasVal) {

        Profile partnerProfile = [SELECT Id FROM Profile WHERE Name = 'Sales Manager (Partner)' LIMIT 1];
        Profile stdProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        String userAlias = aliasVal.length() > 8 ? aliasVal.substring(0,8) : aliasVal;
        String mgrAlias  = ('mgr' + aliasVal).length() > 8 ? ('mgr' + aliasVal).substring(0,8) : ('mgr' + aliasVal);

        User managerUser = new User(
            FirstName = 'Manager',
            LastName = 'User',
            Alias = mgrAlias,
            Email = 'mgr' + aliasVal + '@test.com',
            Username = 'mgr' + aliasVal + System.currentTimeMillis() + '@test.com',
            ProfileId = stdProfile.Id,
            TimeZoneSidKey = 'GMT',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            IsActive = true
        );
        insert managerUser;

        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Alias = userAlias,
            Email = aliasVal + '@test.com',
            Username = aliasVal + System.currentTimeMillis() + '@test.com',
            ProfileId = partnerProfile.Id,
            TimeZoneSidKey = 'GMT',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ContactId = contactId,
            ManagerId = managerUser.Id,
            IsActive = true
        );

        insert u;
        return u;
    }

    @isTest
    static void testDealerAllVehicles() {
        Contact dealerContact = [SELECT Id FROM Contact WHERE LastName = 'Dealer Contact' LIMIT 1];
        User u = createPartnerUser(dealerContact.Id, 'duser');

        System.runAs(u){
            Test.startTest();
            AllVehiclesController.getVehicles(10, null, null, null);
            Test.stopTest();
        }
    }

    @isTest
    static void testDealerSoldVehicles() {
        Contact dealerContact = [SELECT Id FROM Contact WHERE LastName = 'Dealer Contact' LIMIT 1];
        User u = createPartnerUser(dealerContact.Id, 'duser2');

        System.runAs(u){
            Test.startTest();
            AllVehiclesController.getVehicles(10, null, null, 'sold');
            Test.stopTest();
        }
    }

    @isTest
    static void testDealerUnsoldVehicles() {
        Contact dealerContact = [SELECT Id FROM Contact WHERE LastName = 'Dealer Contact' LIMIT 1];
        User u = createPartnerUser(dealerContact.Id, 'duser3');

        System.runAs(u){
            Test.startTest();
            AllVehiclesController.getVehicles(10, null, null, 'unsold');
            Test.stopTest();
        }
    }

    @isTest
    static void testServiceCenterVehicles() {
        Contact scContact = [SELECT Id FROM Contact WHERE LastName = 'SC Contact' LIMIT 1];
        User u = createPartnerUser(scContact.Id, 'scuser');

        System.runAs(u){
            Test.startTest();
            AllVehiclesController.getVehicles(10, null, null, null);
            Test.stopTest();
        }
    }

    @isTest
    static void testSearch() {
        Contact dealerContact = [SELECT Id FROM Contact WHERE LastName = 'Dealer Contact' LIMIT 1];
        User u = createPartnerUser(dealerContact.Id, 'duser4');

        System.runAs(u){
            Test.startTest();
            AllVehiclesController.getVehicles(10, null, 'VIN1', null);
            Test.stopTest();
        }
    }
}