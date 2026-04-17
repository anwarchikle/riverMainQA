@IsTest
public class RecordsSharingServiceTest {

    @IsTest
    static void testShareRecordsWithShipmentAndProductRequestUpdate() {

        // -------------------------------
        // STEP 1: Setup UserRole and Portal Profile
        // -------------------------------
        UserRole ur = new UserRole(
            Name = 'Test Role ' + System.currentTimeMillis()
        );
        insert ur;

        Profile portalProfile = [
            SELECT Id
            FROM Profile
            WHERE UserType IN ('CustomerCommunity', 'PowerCustomerSuccess')
            LIMIT 1
        ];

        System.runAs(new User(Id = UserInfo.getUserId())) {

            // Assign role to current user to avoid MIXED_DML
            User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId()];
            u.UserRoleId = ur.Id;
            update u;

            // -------------------------------
            // STEP 2: Setup Account, Contact, and Portal User
            // -------------------------------
            Account acc = new Account(Name = 'Test Account');
            insert acc;

            Contact con = new Contact(
                LastName = 'Test Contact',
                AccountId = acc.Id,
                Phone = '4567890987'
            );
            insert con;

            User portalUser = new User(
                FirstName = 'Portal',
                LastName = 'User',
                Email = 'portaluser2@test.com',
                Username = 'portaluser2' + System.currentTimeMillis() + '@test.com',
                Alias = 'puser2',
                TimeZoneSidKey = 'America/New_York',
                LocaleSidKey = 'en_US',
                EmailEncodingKey = 'UTF-8',
                LanguageLocaleKey = 'en_US',
                ProfileId = portalProfile.Id,
                ContactId = con.Id
            );
            insert portalUser;

            // -------------------------------
            // STEP 3: Create Product Request (Standard Object)
            // -------------------------------
            ProductRequest pr = new ProductRequest(
                OwnerId = portalUser.Id
            );
            insert pr;

            // -------------------------------
            // STEP 4: Update ProductRequest to cover update event
            // -------------------------------
            pr.ShipmentType = 'STK';
            update pr;

            // -------------------------------
            // STEP 5: Create Order linked to Product Request
            // -------------------------------
            Order ord = new Order(
                Name = 'Test Order',
                Status = 'Draft',
                EffectiveDate = Date.today(),
                AccountId = acc.Id,
                Purchase_Order__c = pr.Id
            );
            insert ord;

            // -------------------------------
            // STEP 6: Create Shipment
            // -------------------------------
            Shipment ship = new Shipment(
                Order__c = ord.Id,
                ShipToName = 'Initial Ship'
            );
            insert ship;

            // -------------------------------
            // STEP 7: Update Shipment to cover update event
            // -------------------------------
            ship.ShipToName = 'Updated Ship Name';
            update ship;

            // -------------------------------
            // STEP 8: Call sharing logic for both objects
            // -------------------------------
            Test.startTest();
            // Share updated Shipment
            RecordsSharingService.shareRecordsDynamically(new List<SObject>{ ship });
            // Share updated ProductRequest
            RecordsSharingService.shareRecordsDynamically(new List<SObject>{ pr });
            Test.stopTest();
        }
    }
}