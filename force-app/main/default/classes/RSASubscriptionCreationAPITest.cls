@IsTest
public class RSASubscriptionCreationAPITest {
     @testSetup
    static void setupData() {
        Account testAccount = new Account(
            Name = 'Test Account 1',
            Type = 'Customer',
            Phone = '0987654321'
        );
        insert testAccount;
        
        Product2 testProduct = new Product2(
            Name = 'Test Product 1',
            IsActive = true,
            ProductCode = 'abcd',
            HSN_Code__c = 'abcd',
            Type__c = 'Vehicle'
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
            Name = 'Test Asset 1',
            AccountId = testAccount.Id,
            Product2Id = testProduct.Id
        );
        insert testAsset;
        
        VehicleDefinition testVD = new VehicleDefinition(
            Name = 'Test VehicleDefinition 1',
            ProductId = testProduct.Id
        );
        insert testVD;
        
        Software_Version__c testSV = new Software_Version__c(
            Name = 'Test Software Version 1'
        );
        insert testSV;
        
        Vehicle testVehicle = new Vehicle(
            Name = 'Test Vehicle 2',
            Account__c = testAccount.Id,
            AssetId = testAsset.Id,
            VehicleDefinitionId = testVD.Id,
            VehicleIdentificationNumber = 'A2B3',
            Software_Version__c = testSV.Id,
            Charger_PC_Number__c = 'abcd',
            PDI_Status_Pass__c = true,
            CurrentOwnerId = testAccount.Id
        );
        insert testVehicle;
    }
  
    @IsTest 
    static void coverMethod() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/createSubscription/A2B3';
        RestContext.request = req;
        RestContext.response = res;
        
        Map<String,Object> payload = new Map<String,Object>();
        Map<String,Object> data = new Map<String,Object>();
        data.put('subscriptionId',6969);
        data.put('startDate','2026-04-24T17:17:25.373Z');
        data.put('expiryDate','2026-04-24T17:17:25.373Z');
        data.put('certificateUrl','https://s3.ap-south-1.amazonaws.com/public-dev-ready/subscriptions/certificate/4231-Bike-Pro-certificate.pdf');
        
        payload.put('data',data);

        String ultiData = JSON.serialize(payload);
        System.debug('ultiData ===> ' + ultiData);


        req.requestBody = Blob.valueof(ultiData);
        
        
        RSASubscriptionCreationAPI.createSubscription();
    }
    
    @IsTest 
    static void coverErrorMethod2() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/createSubscription/';
        RestContext.request = req;
        RestContext.response = res;
        
        Map<String,Object> payload = new Map<String,Object>();
        Map<String,Object> data = new Map<String,Object>();
        data.put('subscriptionId',6969);
        data.put('startDate','2026-04-24T17:17:25.373Z');
        data.put('expiryDate','2026-04-24T17:17:25.373Z');
        data.put('certificateUrl','https://s3.ap-south-1.amazonaws.com/public-dev-ready/subscriptions/certificate/4231-Bike-Pro-certificate.pdf');
        
        payload.put('data',data);

        String ultiData = JSON.serialize(payload);
        System.debug('ultiData ===> ' + ultiData);


        req.requestBody = Blob.valueof(ultiData);
        
        
        RSASubscriptionCreationAPI.createSubscription();
    }
    
    @IsTest 
    static void coverErrorMethod3() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/createSubscription/A2B';
        RestContext.request = req;
        RestContext.response = res;
        
        Map<String,Object> payload = new Map<String,Object>();
        Map<String,Object> data = new Map<String,Object>();
        data.put('subscriptionId',6969);
        data.put('startDate','2026-04-24T17:17:25.373Z');
        data.put('expiryDate','2026-04-24T17:17:25.373Z');
        data.put('certificateUrl','https://s3.ap-south-1.amazonaws.com/public-dev-ready/subscriptions/certificate/4231-Bike-Pro-certificate.pdf');
        
        payload.put('data',data);

        String ultiData = JSON.serialize(payload);
        System.debug('ultiData ===> ' + ultiData);


        req.requestBody = Blob.valueof(ultiData);
        
        
        RSASubscriptionCreationAPI.createSubscription();
    }
     @IsTest 
    static void coverErrorMethod4() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/createSubscription/A2B3';
        RestContext.request = req;
        RestContext.response = res;
        
        Map<String,Object> payload = new Map<String,Object>();
        Map<String,Object> data = new Map<String,Object>();
        //data.put('subscriptionId',6969);
        data.put('startDate','2026-04-24T17:17:25.373Z');
        data.put('expiryDate','2026-04-24T17:17:25.373Z');
        data.put('certificateUrl','https://s3.ap-south-1.amazonaws.com/public-dev-ready/subscriptions/certificate/4231-Bike-Pro-certificate.pdf');
        
        payload.put('data',data);

        String ultiData = JSON.serialize(payload);
        System.debug('ultiData ===> ' + ultiData);


        req.requestBody = Blob.valueof(ultiData);
        
        
        RSASubscriptionCreationAPI.createSubscription();
    }
    @IsTest 
    static void coverErrorMethod5() {
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestURI = '/services/apexrest/createSubscription/A2B3';
        RestContext.request = req;
        RestContext.response = res;
        
        Map<String,Object> payload = new Map<String,Object>();
        Map<String,Object> data = new Map<String,Object>();
        data.put('subscriptionId',6969);
        //data.put('startDate','2026-04-24T17:17:25.373Z');
        data.put('expiryDate','2026-04-24T17:17:25.373Z');
        data.put('certificateUrl','https://s3.ap-south-1.amazonaws.com/public-dev-ready/subscriptions/certificate/4231-Bike-Pro-certificate.pdf');
        
        payload.put('data',data);

        String ultiData = JSON.serialize(payload);
        System.debug('ultiData ===> ' + ultiData);


        req.requestBody = Blob.valueof(ultiData);
        
        
        RSASubscriptionCreationAPI.createSubscription();
    }


}