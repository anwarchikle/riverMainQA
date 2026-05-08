@IsTest
public class RSASubscriptionCreationQueueable_Test {
    @IsTest
    static void coverMethod(){
        
        Website_Creds__c rwd = new Website_Creds__c(Name='Website Creds', BaseURL__c='https://dummywebsite.com');
        insert rwd;
        
        RSA_Token_Manager__c r = new RSA_Token_Manager__c();
        r.Access_Token__c = 'test123';
        r.Refresh_Token__c = 'refresh123';
        r.Last_Access_Token_Generation_Time__c = System.now().addHours(-2);
        r.Last_Refresh_Token_Generation_Time__c = System.now().addDays(-10);
        insert r;
        
        RSA_Client_Creds__c creds = new RSA_Client_Creds__c();
        creds.Name = 'RSA Creds';
        creds.Base_URL__c = 'https://www.test.com';
        creds.Client_Id__c = 'cli123';
        creds.Client_Secret__c = 'cse123';
        creds.Key_Id__c = 'key123';
        insert creds;
        
        
         Account testAccount = new Account(Name = 'Test Account',Type='Customer',Phone='0987654321',Center_Code__c='292001',Email__c='test@example.com');
        insert testAccount;
        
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
        
        Vehicle testVehicle = new Vehicle(Name='Test Vehicle', Account__c=testAccount.Id, AssetId=testAsset.Id,  VehicleDefinitionId=testVD.Id, VehicleIdentificationNumber='A2B3',  Software_Version__c=testSV.Id, Charger_PC_Number__c='abcd',PDI_Status_Pass__c=true,Purchased_Date__c = System.Today(),ChassisNumber='5342',Vehicle_Details__c='B123',EngineNumber='E321',CurrentOwnerId=testAccount.Id);
        insert testVehicle;
        
        AssetMilestone asm = new AssetMilestone(Name = 'ASM1', MilestoneDate = Date.today().addMonths(2),  Stage = 'Active', AssetId = testAsset.Id, UsageType = 'Automotive', MilestoneType = 'PDI', VehicleId = testVehicle.Id);
        insert asm;
        
        Order oldOrder = new Order( AccountId = testAccount.Id, Status__c = 'Processing',Status='Processing',Assigned_Vehicle__c = testVehicle.Id,EffectiveDate = Date.today(),Pricebook2Id = stdPrBk,Payment_Status__c = 'Completed', Contact__c = con.id,Booking_Form_File_URL__c='test.pdf',Website_Order_Id__c='TestABC!@#',Allotment_In_Process_File_URL__c='testInvoice.pdf');
        insert oldOrder;
       
        OrderItem testOrderItem = new OrderItem( OrderId = oldOrder.Id, Product2Id = testProduct.Id, UnitPrice = 100.0, Quantity = 1, PricebookEntryId = testPricebookEntry.Id,Type__c='Vehicle');
        insert testOrderItem;
        
        Order_Invoice__c o = new Order_Invoice__c (Invoice_Type__c='Vehicle Invoice',Order__c=oldOrder.Id,Name='test',Invoice_Number__c='ab1cd2');
        insert o;
        
        List<Id> orderIds = new List<Id>{oldOrder.Id};
            
        RSASubscriptionCreation.rsaWrapper rr = new RSASubscriptionCreation.rsaWrapper();
        rr.customerName = 'Test';
        rr.customerPhone = '0987653212';
        rr.orderId = oldOrder.Id;
        rr.rsaSellerId = 'Test';
        rr.vin = 'A2B3';
        rr.vrn = 'test123';
        
        Map<Id,RSASubscriptionCreation.rsaWrapper> wrapperValues = new Map<Id,RSASubscriptionCreation.rsaWrapper>();
        wrapperValues.put(oldOrder.Id,rr);
        
        
        /*Test.setMock(HttpCalloutMock.class, new HttpCalloutMockRSASuccess());  
        Test.setMock(HttpCalloutMock.class, new HttpCalloutMockPlanId());*/
        
        Test.setMock(HttpCalloutMock.class, new HttpCalloutMockMulti());

        Test.startTest();
        
        RSASubscriptionCreationQueueable queueableJob = new RSASubscriptionCreationQueueable(orderIds,wrapperValues);
        System.enqueueJob(queueableJob);
        
        Test.stopTest();   
        
        
    }
    
     @IsTest
    static void coverMethodError(){
        
        Website_Creds__c rwd = new Website_Creds__c(Name='Website Creds', BaseURL__c='https://dummywebsite.com');
        insert rwd;
        
        RSA_Token_Manager__c r = new RSA_Token_Manager__c();
        r.Access_Token__c = 'test123';
        r.Refresh_Token__c = 'refresh123';
        r.Last_Access_Token_Generation_Time__c = System.now().addHours(-2);
        r.Last_Refresh_Token_Generation_Time__c = System.now().addDays(-10);
        insert r;
        
        RSA_Client_Creds__c creds = new RSA_Client_Creds__c();
        creds.Name = 'RSA Creds';
        creds.Base_URL__c = 'https://www.test.com';
        creds.Client_Id__c = 'cli123';
        creds.Client_Secret__c = 'cse123';
        creds.Key_Id__c = 'key123';
        insert creds;
        
        
         Account testAccount = new Account(Name = 'Test Account',Type='Customer',Phone='0987654321',Center_Code__c='292001',Email__c='test@example.com');
        insert testAccount;
        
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
        
        Vehicle testVehicle = new Vehicle(Name='Test Vehicle', Account__c=testAccount.Id, AssetId=testAsset.Id,  VehicleDefinitionId=testVD.Id, VehicleIdentificationNumber='A2B3',  Software_Version__c=testSV.Id, Charger_PC_Number__c='abcd',PDI_Status_Pass__c=true,Purchased_Date__c = System.Today(),ChassisNumber='5342',Vehicle_Details__c='B123',EngineNumber='E321',CurrentOwnerId=testAccount.Id);
        insert testVehicle;
        
        AssetMilestone asm = new AssetMilestone(Name = 'ASM1', MilestoneDate = Date.today().addMonths(2),  Stage = 'Active', AssetId = testAsset.Id, UsageType = 'Automotive', MilestoneType = 'PDI', VehicleId = testVehicle.Id);
        insert asm;
        
        Order oldOrder = new Order( AccountId = testAccount.Id, Status__c = 'Processing',Status='Processing',Assigned_Vehicle__c = testVehicle.Id,EffectiveDate = Date.today(),Pricebook2Id = stdPrBk,Payment_Status__c = 'Completed', Contact__c = con.id,Booking_Form_File_URL__c='test.pdf',Website_Order_Id__c='TestABC!@#',Allotment_In_Process_File_URL__c='testInvoice.pdf');
        insert oldOrder;
       
        OrderItem testOrderItem = new OrderItem( OrderId = oldOrder.Id, Product2Id = testProduct.Id, UnitPrice = 100.0, Quantity = 1, PricebookEntryId = testPricebookEntry.Id,Type__c='Vehicle');
        insert testOrderItem;
        
        Order_Invoice__c o = new Order_Invoice__c (Invoice_Type__c='Vehicle Invoice',Order__c=oldOrder.Id,Name='test',Invoice_Number__c='ab1cd2');
        insert o;
        
        List<Id> orderIds = new List<Id>{oldOrder.Id};
            
        RSASubscriptionCreation.rsaWrapper rr = new RSASubscriptionCreation.rsaWrapper();
        rr.customerName = 'Test';
        rr.customerPhone = '0987653212';
        rr.orderId = oldOrder.Id;
        rr.rsaSellerId = '123';
        rr.vin = 'A2B3';
        rr.vrn = 'test123';
        
        Map<Id,RSASubscriptionCreation.rsaWrapper> wrapperValues = new Map<Id,RSASubscriptionCreation.rsaWrapper>();
        wrapperValues.put(oldOrder.Id,rr);
        
        
        Test.setMock(HttpCalloutMock.class, new HttpCalloutMockMultiError());

        Test.startTest();
        
        RSASubscriptionCreationQueueable queueableJob = new RSASubscriptionCreationQueueable(orderIds,wrapperValues);
        System.enqueueJob(queueableJob);
        
        Test.stopTest();   
        
        
    }
   
    
    public class HttpCalloutMockMulti implements HttpCalloutMock {
    public HTTPResponse respond(HTTPRequest req) {

        HttpResponse res = new HttpResponse();
        res.setHeader('Content-Type', 'application/json');

        if(req.getEndpoint().contains('subscription-plans')) {

            res.setStatusCode(200);
            res.setBody('{"success":true,"data":[{"planId":3}]}');

        } else if(req.getEndpoint().contains('subscription-creation-new')) {

            res.setStatusCode(201);
            res.setBody('{"success":true,"data":{"subscriptionId":4231,"startDate":"2026-04-24","expiryDate":"2026-11-10","certificateUrl":"test.pdf"}}');

        } else {

            res.setStatusCode(200);
            res.setBody('{}');
        }

        return res;
    }
}
    
    
    public class HttpCalloutMockMultiError implements HttpCalloutMock {
    public HTTPResponse respond(HTTPRequest req) {

        HttpResponse res = new HttpResponse();
        res.setHeader('Content-Type', 'application/json');

        if(req.getEndpoint().contains('subscription-plans')) {

            res.setStatusCode(200);
            res.setBody('{"success":true,"data":[{"planId":3}]}');

        } else if(req.getEndpoint().contains('subscription-creation-new')) {

            res.setStatusCode(400);
            res.setBody('{"success":false,"data":{"subscriptionId":4231,"startDate":"2026-04-24","expiryDate":"2026-11-10","certificateUrl":"test.pdf"}}');

        } else {

            res.setStatusCode(200);
            res.setBody('{}');
        }

        return res;
    }
}
   

}