@isTest
public class OzonetelOrderRTOQueueTest {

    @isTest 
    static void testOrderUpdate1(){

        Ozontel_Whatsaap_Msg__c config = new Ozontel_Whatsaap_Msg__c(
            Name = 'battery_care_rto',
            End_Point__c = 'https://test.com',
            Api_Key__c = 'testkey',
            Template_Name__c = 'battery_care_19_april'
        );
        insert config;

        Website_Creds__c mockIntegrations = new Website_Creds__c(
            BaseURL__c = 'https://river-crm-apis.dev.rideriver.com',
            Name = 'Website Creds',
            ClientId__c = '7f2a1bk826eb5179ec8e357340408fd444ab3ssbb1d5fb40a06f6eac590f6b8d51bea40886bf80cd388813f296effa4269550ce98d4e4e5c7e582da19e9faff0',
            ClientSecret__c = 'a7ebb3r90eaa4eac1a356c351a0f7c5fdesa87c87010298fa84bc728d6db305638b68b6bce984110e8d70fd2e39eab0dbcdd2b5264570ae77e320acb6937afe32'
        );
        insert mockIntegrations;
        
        Account testAccount = new Account(
            Name = 'Test Account 1',
            Type = 'Customer',
            Phone = '7834878789'
        );
        insert testAccount;
        
        Schema.Location testLocation = new Schema.Location(
            Name = 'Test Location',
            LocationType = 'State',
            State__c = 'Karnataka'
        );
        insert testLocation;
        
        Contact con = new Contact(
            LastName ='Dinesh 1',
            Phone = '7834878789',
            AccountId = testAccount.Id,
            Location__c = testLocation.Id
        );
        insert con;
        
        Product2 testProduct = new Product2(
            Name = 'Test Product 1',
            IsActive = true,
            ProductCode='abcd',
            HSN_Code__c='abcd',
            Type__c='Vehicle'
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
            Name='Test Asset 1',
            AccountId=testAccount.Id,
            Product2Id=testProduct.Id
        );
        insert testAsset;
        
        VehicleDefinition testVD = new VehicleDefinition(
            Name='Test VehicleDefinition 1',
            ProductId=testProduct.Id
        );
        insert testVD;
        
        Software_Version__c testSV = new Software_Version__c(
            Name='Test Software Version 1'
        );
        insert testSV;
        
        Vehicle testVehicle = new Vehicle(
            Name='Test Vehicle 2',
            Account__c=testAccount.Id,
            AssetId=testAsset.Id,
            VehicleDefinitionId=testVD.Id,
            VehicleIdentificationNumber='A2B3',
            Software_Version__c=testSV.Id,
            Charger_PC_Number__c='abcd',
            PDI_Status_Pass__c=true
        );
        insert testVehicle;
        
        Order oldOrder = new Order(
            AccountId = testAccount.Id,
            Status = 'Draft',
            Assigned_Vehicle__c = testVehicle.Id,
            EffectiveDate = Date.today(),
            Pricebook2Id = stdPrBk,
            Contact__c = con.Id            
        );
        insert oldOrder;

        Test.setMock(HttpCalloutMock.class, new SuccessMock());

        Test.startTest();
		
        oldOrder.Status = 'Pre Invoice';
        update oldOrder;
        
        oldOrder.Status = 'RTO Registration';
        update oldOrder;

        Test.stopTest();

    }

    @isTest
    static void testFailedResponse(){

        Ozontel_Whatsaap_Msg__c config = new Ozontel_Whatsaap_Msg__c(
            Name = 'battery_care_rto',
            End_Point__c = 'https://test.com',
            Api_Key__c = 'testkey',
            Template_Name__c = 'battery_care_19_april'
        );
        insert config;

        Account acc = new Account(
            Name = 'Test Account',
            Phone = '7834878789'
        );
        insert acc;

        Order ord = new Order(
            AccountId = acc.Id,
            Status = 'Draft',
            EffectiveDate = Date.today()
        );
        insert ord;

        Test.setMock(HttpCalloutMock.class, new FailedMock());

        Test.startTest();

        System.enqueueJob(
            new OzonetelOrderRTOQueue(new List<Id>{ord.Id})
        );

        Test.stopTest();

        List<Integration_log__c> logs = [
            SELECT Id, Status__c
            FROM Integration_log__c
        ];
    }

    public class SuccessMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {

            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"status":"success"}');

            return res;
        }
    }

    public class FailedMock implements HttpCalloutMock {

        public HTTPResponse respond(HTTPRequest req) {

            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('{"status":"failed"}');

            return res;
        }
    }
}