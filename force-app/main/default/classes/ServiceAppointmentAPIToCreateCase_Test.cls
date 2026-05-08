@IsTest
public class ServiceAppointmentAPIToCreateCase_Test {
    @IsTest
    static void coverMethod(){
        
        Account testAccount = new Account(Name = 'Test Account 0',Type='Customer',Phone='0987654321',Center_Code__c='292001',Email__c='test@example.com');
        insert testAccount;
        
        Account dealerAccount = new Account(Name = 'Test Account 1',Phone='0987654322',Center_Code__c='292002',Email__c='test1@example.com',Type='Service Center');
        insert dealerAccount;
        
        Account serviceCentre = new Account(Name = 'Test Account 2',Phone='0987654323',Center_Code__c='292003',Email__c='test2@example.com',Service_Center__c = dealerAccount.Id,Type='Dealer');
        insert serviceCentre;
        
        Schema.Location testLocation = new Schema.Location(Name = 'Test Location', LocationType = 'State',State__c = 'Karnataka');
        insert testLocation;
        
        Contact con = new Contact(LastName ='Dinesh',Phone = '7834878789',AccountId = testAccount.id,Location__c=testLocation.Id,Role_Type__c='Sales');
        insert con;
        
        Product2 testProduct = new Product2(Name = 'Test Product', IsActive = true,ProductCode='RV-EW-1',HSN_Code__c='abcd',Type__c='Vehicle',Colour__c='Black');
        insert testProduct;
        
        Id stdPrBk = Test.getStandardPricebookId();
        PricebookEntry testPricebookEntry = new PricebookEntry(
            Product2Id = testProduct.Id,
            Pricebook2Id = stdPrBk,
            UnitPrice = 100.0,	
            IsActive = true
        );
        insert testPricebookEntry;
        
        Asset testAsset = new Asset(Name='Test Asset',AccountId=testAccount.Id,	Product2Id=testProduct.Id);
        insert testAsset;
        
        VehicleDefinition testVD = new VehicleDefinition(Name='Test VehicleDefinition',ProductId=testProduct.Id);
        insert testVD;
        
        Software_Version__c testSV = new Software_Version__c(Name='Test Software Version');
        insert testSV;
        
        Vehicle testVehicle = new Vehicle(Name='Test Vehicle', Account__c=testAccount.Id, AssetId=testAsset.Id,  VehicleDefinitionId=testVD.Id, VehicleIdentificationNumber='A2B3',  Software_Version__c=testSV.Id, Charger_PC_Number__c='abcd',PDI_Status_Pass__c=true,Purchased_Date__c = System.Today(),ChassisNumber='5342',Vehicle_Details__c='B123',EngineNumber='E321',CurrentOwnerId=testAccount.Id,Dealer__c = dealerAccount.Id);
        insert testVehicle;
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        RestContext.request = req;
        RestContext.response = res;
        
        Map<String,Object> payload = new Map<String,Object>();
        payload.put('customer_id',String.valueof(testAccount.Id));
        payload.put('phone_number','0987654321');
        payload.put('case_type','Service Appointment');
        
        String body = JSON.serialize(payload);
        
        req.requestBody = Blob.valueOf(body);
        
        Test.startTest();
        ServiceAppointmentAPIToCreateCase.createCase();
        Test.stopTest();
        
    }
    @IsTest
    static void coverMethodError(){
        
        Account testAccount = new Account(Name = 'Test Account 0',Type='Customer',Phone='0987654321',Center_Code__c='292001',Email__c='test@example.com');
        insert testAccount;
        
        Account dealerAccount = new Account(Name = 'Test Account 1',Phone='0987654322',Center_Code__c='292002',Email__c='test1@example.com',Type='Service Center');
        insert dealerAccount;
        
        Account serviceCentre = new Account(Name = 'Test Account 2',Phone='0987654323',Center_Code__c='292003',Email__c='test2@example.com',Service_Center__c = dealerAccount.Id,Type='Dealer');
        insert serviceCentre;
        
        Schema.Location testLocation = new Schema.Location(Name = 'Test Location', LocationType = 'State',State__c = 'Karnataka');
        insert testLocation;
        
        Contact con = new Contact(LastName ='Dinesh',Phone = '7834878789',AccountId = testAccount.id,Location__c=testLocation.Id,Role_Type__c='Sales');
        insert con;
        
        Product2 testProduct = new Product2(Name = 'Test Product', IsActive = true,ProductCode='RV-EW-1',HSN_Code__c='abcd',Type__c='Vehicle',Colour__c='Black');
        insert testProduct;
        
        Id stdPrBk = Test.getStandardPricebookId();
        PricebookEntry testPricebookEntry = new PricebookEntry(
            Product2Id = testProduct.Id,
            Pricebook2Id = stdPrBk,
            UnitPrice = 100.0,	
            IsActive = true
        );
        insert testPricebookEntry;
        
        Asset testAsset = new Asset(Name='Test Asset',AccountId=testAccount.Id,	Product2Id=testProduct.Id);
        insert testAsset;
        
        VehicleDefinition testVD = new VehicleDefinition(Name='Test VehicleDefinition',ProductId=testProduct.Id);
        insert testVD;
        
        Software_Version__c testSV = new Software_Version__c(Name='Test Software Version');
        insert testSV;
        
        Vehicle testVehicle = new Vehicle(Name='Test Vehicle', Account__c=testAccount.Id, AssetId=testAsset.Id,  VehicleDefinitionId=testVD.Id, VehicleIdentificationNumber='A2B3',  Software_Version__c=testSV.Id, Charger_PC_Number__c='abcd',PDI_Status_Pass__c=true,Purchased_Date__c = System.Today(),ChassisNumber='5342',Vehicle_Details__c='B123',EngineNumber='E321',CurrentOwnerId=testAccount.Id,Dealer__c = dealerAccount.Id);
        insert testVehicle;
        
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        
        RestContext.request = req;
        RestContext.response = res;
        
        Map<String,Object> payload = new Map<String,Object>();
        payload.put('customer_id','invalid_id');
        payload.put('phone_number','0987654321');
        payload.put('case_type','Service Appointment');
        
        String body = JSON.serialize(payload);
        
        req.requestBody = Blob.valueOf(body);
        
        Test.startTest();
        ServiceAppointmentAPIToCreateCase.createCase();
        Test.stopTest();
        
    }
}