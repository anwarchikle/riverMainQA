@isTest
public class WorkOrderLineItemControllerTest {
    // Common test data setup
    @testSetup
    static void setupTestData() {
        
        Account dealerAccount = new Account(Name = 'Test Name',Type = 'Dealer',Phone='9011113248', Email__c = 'dealer@test.com' );
        dealerAccount.Account_Number__c = '47723745723457';
        dealerAccount.Bank_Name__c = 'Canara';
        dealerAccount.Center_Code__c = 'BR';
        dealerAccount.Invoice_Sequence__c = 0;
        dealerAccount.GST_City__c = 'Bangalore';
        dealerAccount.GST_State__c = 'Karnataka';
        dealerAccount.GST_Street__c = '121 Super Street';
        dealerAccount.GST_Zip_Postal_Code__c = '889909';
        dealerAccount.GSTIN_Number__c = '8478374583784';
        
        insert dealerAccount;
         
        Schema.Location l2 = new Schema.Location(); 
        l2.Name = 'Warehouse 1';
        l2.LocationType = 'Secondary';
        l2.IsInventoryLocation = true;
        insert l2;
        
        Contact contacts = new Contact(lastName='test Contact', Primary_contact__c=true, FirstName='Test name', Phone='6767676767', email='testemail@gmail.com', AccountId=dealerAccount.Id,Location__c =l2.Id    );
        insert contacts; 
        
        
        /*
        Id pricebookId = Test.getStandardPricebookId();
        Pricebook2 standardPricebook = new Pricebook2(
            Id = pricebookId,
            IsActive = true
        );
        update standardPricebook;       

        Product2 testProduct = new Product2(
            Name = 'Test Product',
            ProductCode = 'TP-001',
            IsActive = true,
            HSN_Code__c = '001',
            Type__c = 'Parts'
        );
        insert testProduct;

        PricebookEntry standardPricebookEntry = new PricebookEntry(
            Pricebook2Id = standardPricebook.Id,
            Product2Id = testProduct.Id,
            UnitPrice = 100, // Set your desired unit price
            IsActive = true
        );
        insert standardPricebookEntry;

        ProductItem p = new ProductItem(Product2Id = testProduct.id,LocationId=l2.Id,Transfer_Quantity__c = 30);
        insert p;
        
         WorkOrder testWorkOrder = new WorkOrder(
            Status = 'New',
            Subject = 'Test Work Order',
            Odometer_Reading__c= 120,
            Pricebook2Id = standardPricebook.Id , // Associate the standard pricebook with the WorkOrder
                Dealer_Contact__c = contacts.id
        );
        insert testWorkOrder;
                WorkOrderLineItem testWorkOrderLineItem = new WorkOrderLineItem(
            WorkOrderId = testWorkOrder.Id,
            PricebookEntryId = standardPricebookEntry.Id, // Use the Pricebook Entry ID here
            Quantity = 1,
            Status = 'New'
        );
        insert testWorkOrderLineItem;
        */
        
        // Create Standard Pricebook
        Id pricebookId = Test.getStandardPricebookId();
        Pricebook2 standardPricebook = new Pricebook2(
            Id = pricebookId,
            State__c = 'Karnataka',
            IsActive = true
        );
        update standardPricebook;
        
        // Create Product2
        Product2 product1 = new Product2(Name = 'Test Product 1', IsActive = true, ProductCode = 'SDFGH3456', HSN_Code__c = 'FGHJK367', Type__c = 'Parts');
        insert product1;
        
        // Create PricebookEntry
        PricebookEntry pricebookEntry1 = new PricebookEntry(Pricebook2Id = standardPricebook.Id, Product2Id = product1.Id, UnitPrice = 100, IsActive = true);
        insert pricebookEntry1;
        
        // Create WorkOrder
        WorkOrder workOrder = new WorkOrder(AccountId = dealerAccount.Id, Status = 'New', Subject = 'Test Work Order', Pricebook2Id = standardPricebook.Id);
        insert workOrder;
        
        // Create WorkOrderLineItem
        WorkOrderLineItem workOrderLineItem1 = new WorkOrderLineItem(
            WorkOrderId = workOrder.Id,  // Link to the created WorkOrder
            Quantity = 2,  // Example Quantity
            UnitPrice = 120,  // Example Price
            PricebookEntryId = pricebookEntry1.Id // Link to the PricebookEntry
        );
        insert workOrderLineItem1;
        
        // Create WorkOrderLineItem
        WorkOrderLineItem workOrderLineItem2 = new WorkOrderLineItem(
            WorkOrderId = workOrder.Id,  // Link to the created WorkOrder
            Quantity = 2,  // Example Quantity
            UnitPrice = 120,  // Example Price
            PricebookEntryId = pricebookEntry1.Id // Link to the PricebookEntry
        );
        
        // Create WorkOrderLineItem
        WorkOrderLineItem workOrderLineItem3 = new WorkOrderLineItem(
            WorkOrderId = workOrder.Id,  // Link to the created WorkOrder
            Quantity = 2,  // Example Quantity
            UnitPrice = 120,  // Example Price
            PricebookEntryId = pricebookEntry1.Id // Link to the PricebookEntry
        );
      	
        Map<String, Object> lineItemData = new Map<String, Object>{
            'PricebookEntryId' => pricebookEntry1.Id,
            'quantity' => 2,
            'UnitPrice' => 120,
            'productId' => product1.Id,
            'Description' => 'Test Part Description',
            'HSN_Code__c' => product1.HSN_Code__c,
            'Type__c' => product1.Type__c
        };
        List<Map<String, Object>> lineItemsData = new List<Map<String, Object>>{ lineItemData };
	
        Product2 product2 = new Product2(Name = 'Test Product 2', IsActive = true, ProductCode = 'SDFGH3456', HSN_Code__c = 'FGHJK367', Type__c = 'Parts');
        insert product2;
        
		PricebookEntry pricebookEntry2 = new PricebookEntry(Pricebook2Id = standardPricebook.Id, Product2Id = product2.Id, UnitPrice = 120, IsActive = true);
        insert pricebookEntry2;
       	
        TFR__c tfr = new TFR__c(
        	VIN_Start__c = 'ME9AACXX1AR195119'
        );
        insert tfr;
        
        TFR_Part_Effect__c tpf = new TFR_Part_Effect__c(
        	TFR__c = tfr.Id
            //Product__c = product1.Id
        );
        insert tpf;
        
        Failure_Code__c fc = new Failure_Code__c(
        	Name = 'Display Blank'
            /*
            VIN_Cut_off__c = tfr.Id,
            TFR_Part_Effect__c = tpf.Id
			*/
        );
        insert fc;
        
        CodeSet cs = new CodeSet(
        	Name = 'Test Code Set',
            Code = 'CS-1212'
        );
        insert cs;
        
        WorkPlan lc1 = new WorkPlan(
        	Name = 'Earth Cable Disconnection Field Fix 1',
            RR_Labour_Code__c = cs.Id,
            ParentRecordId = workOrder.Id
        );
        //insert lc1;
        
        WorkPlan lc2 = new WorkPlan(
        	Name = 'Earth Cable Disconnection Field Fix 2',
            RR_Labour_Code__c = cs.Id,
            ParentRecordId = workOrder.Id
        );
        //insert lc2;
        
        
		TFR_Labour_Effect__c tle = new TFR_Labour_Effect__c(
        	//Code_Set__c = cs.Id,
            Failure_Code__c = fc.Id
        );
        insert tle;
        
        
        // Create WorkOrderLineItem
        WorkOrderLineItem workOrderLineItem11 = new WorkOrderLineItem(
            WorkOrderId = workOrder.Id,  // Link to the created WorkOrder
            Quantity = 2,  // Example Quantity
            UnitPrice = 120,  // Example Price
            PricebookEntryId = pricebookEntry1.Id, // Link to the PricebookEntry
            Failure_Code__c = fc.Id
        );
        insert workOrderLineItem11;
        
        Test.startTest();
        WorkOrderLineItemController.getAvailableQuantity(product1.id,workOrder.id);
        WorkOrderLineItemController.getPricebookEntry(product1.id);
        WorkOrderLineItemController.createWorkOrderLineItemsold(new List<WorkOrderLineItem>{workOrderLineItem2});
        WorkOrderLineItemController.InsertRelatedLabourCodefromPartFailureCodeOLd(new List<WorkOrderLineItem>{workOrderLineItem2});
        WorkOrderLineItemController.InsertRelatedLabourCodefromPartFailureCodeOLd(new List<WorkOrderLineItem>{workOrderLineItem11});
        WorkOrderLineItemController.InsertRelatedLabourCodefromPartFailureCode(new List<WorkOrderLineItem>{workOrderLineItem11});
        WorkOrderLineItemController.createWorkOrderLineItems(new List<WorkOrderLineItem>{workOrderLineItem3});
        WorkOrderLineItemController.insertWorkOrderLineItems(workOrder.Id, lineItemsData, workOrderLineItem1.Id);
        Test.stopTest();
    }

    // Test method for getting related work order line items
    @isTest
    static void testGetRelatedWorkOrderLineItems() {
        // Retrieve the test work order
        List<WorkOrder> workOrders = [SELECT Id FROM WorkOrder LIMIT 1];
        System.debug('Retrieved workOrders: ' + workOrders);

        // Assert that at least one WorkOrder exists
        //System.assertNotEquals(0, workOrders.size(), 'No WorkOrders found');

        WorkOrder testWorkOrder = workOrders[0];
        System.debug('Using testWorkOrder: ' + testWorkOrder.Id);
         
        list<WorkOrderLineItem> workitemRecv = [SELECT Id FROM WorkOrderLineItem LIMIT 1];
        //System.assertNotEquals(0, workitemRecv.size(),'No WorkOrders found');
        WorkOrderLineItem testWorkOrderLineItem = workitemRecv[0];                   
        // Call the method to test
        Test.startTest();
        List<WorkOrderLineItem> result = WorkOrderLineItemController.getRelatedWorkOrderLineItems(testWorkOrder.Id);
        WorkOrderLineItemController.getWarrantyForJobCard(testWorkOrder.id);
        WorkOrderLineItemController.deleteWorkOrderLineItemApex(testWorkOrderLineItem.id, testWorkOrder.id);
        Test.stopTest();
        System.debug('Retrieved WorkOrderLineItems: ' + result);

        /*
        // Verify the results
        System.assertEquals(1, result.size(), 'Result size should be 1');
        System.assertEquals(testWorkOrder.Id, result[0].WorkOrderId, 'WorkOrderId should match the test Work Order Id');
        System.assertEquals(1, result[0].Quantity, 'Quantity should be 1');
        System.assertEquals('New', result[0].Status, 'Status should be "New"');
		*/
    }
   

}