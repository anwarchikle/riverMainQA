@isTest
public class Test_TFRController {

    @TestSetup
    static void setupTestData() {
        TFR__c tfr = new TFR__c(
            VIN_Start__c = 'TESTVIN1234567890',
            Is_Active__c = true,
            Description__c = 'Test TFR'
        );
        insert tfr;

        Product2 testProduct = new Product2(
            Name = 'Test Product',
            ProductCode = 'TEST123',
            HSN_Code__c = '87119091',
            Type__c = 'Parts'
        );
        insert testProduct;

        Pricebook2 standardPricebook = new Pricebook2(
            Id = Test.getStandardPricebookId(),
            IsActive = true
        );
        update standardPricebook;
        
        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = standardPricebook.Id,
            Product2Id = testProduct.Id,
            UnitPrice = 100.00,
            IsActive = true
        );
        insert pbe;

        Failure_Code__c failureCode = new Failure_Code__c(
            Name = 'Test Failure Code',
            VIN_Cut_off__c = tfr.Id
        );
        insert failureCode;

        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Account serviceCenter = new Account(
            Name = 'River Service Center - Test',
            Type = 'Service Center',
            Center_Code__c='HQ'
        );
        insert serviceCenter;

        WorkOrder testWorkOrder = new WorkOrder(
            Status = 'New',
            Service_Center__c = serviceCenter.Id,
            Pricebook2Id = standardPricebook.Id
        );
        insert testWorkOrder;
		
        // Create CodeSet for Labour Effects
        CodeSet cs = new CodeSet(
            Name = 'Test Labour CodeSet',
            Code = 'LAB-1001',
            IsActive = true
        );
        insert cs;
        
        WorkPlan testWorkPlan = new WorkPlan(
            WorkOrderId = testWorkOrder.Id,
            Name='motor R&R',
            RR_Labour_Code__c = cs.Id
        );
        insert testWorkPlan;

        WorkOrderLineItem testWoli = new WorkOrderLineItem(
            WorkOrderId = testWorkOrder.Id,
            PricebookEntryId = pbe.Id
            
        );
        insert testWoli;
    }

    @IsTest
    static void testGetExistingVIN() {
        Test.startTest();
        List<TFR__c> result = TFRController.getExistingVIN();
        Test.stopTest();
    }


    @IsTest
    static void testVerifyExistingTFR() {
        WorkPlan wp = [SELECT Id FROM WorkPlan LIMIT 1];
        
        Test.startTest();
        TFRController.TFRWrapperSample result = TFRController.verifyExistingTFR(wp.Id);
        Test.stopTest();
    }

    @IsTest
    static void testVerifyExistingTFRWithWOLI() {
        WorkOrderLineItem woli = [SELECT Id FROM WorkOrderLineItem LIMIT 1];
        
        Test.startTest();
        TFRController.TFRWrapperSample result = TFRController.verifyExistingTFR(woli.Id);
        Test.stopTest();
    }

    @IsTest
    static void testVeripartWithActionWithPlanApex() {
        WorkOrder wo = [SELECT Id FROM WorkOrder LIMIT 1];
        
        Test.startTest();
        TFRController.actionPlanWrapper result = TFRController.VeripartWithActionWithPlanApex(wo.Id);
        Test.stopTest();
    }

    @IsTest
    static void testIsVIN2AfterVIN1() {
        Test.startTest();
        Boolean result = TFRController.isVIN2AfterVIN1('TESTVIN1234567890', 'TESTVIN1234567891');
        Test.stopTest();
    }

    @IsTest
    static void testCheckTFRValidation() {
        Failure_Code__c fc = [SELECT Id FROM Failure_Code__c LIMIT 1];
        
        Test.startTest();
        TFRController.TFRValidationWrapper result = TFRController.checkTFRValidation('TESTVIN1234567891', fc.Id);
        Test.stopTest();
    }

  

    @IsTest
    static void testUpdatePartsTFRform() {
        WorkOrderLineItem woli = [SELECT Id FROM WorkOrderLineItem LIMIT 1];
        woli.TFR_Required__c = true;
        
        Test.startTest();
        String result = TFRController.updatePartsTFRform(new List<WorkOrderLineItem>{woli});
        Test.stopTest();
    }

    @IsTest
    static void testGetFailureCodes() {
        Test.startTest();
        List<Failure_Code__c> result = TFRController.getFailureCodes();
        Test.stopTest();
    }

    @IsTest
    static void testDeleteFailureCode() {
        Failure_Code__c fc = [SELECT Id FROM Failure_Code__c LIMIT 1];
        
        Test.startTest();
        TFRController.deleteFailureCode(fc.Id);
        Test.stopTest();
    }

    @IsTest
    static void testGetTFRRelatedWp() {
        WorkOrder wo = [SELECT Id FROM WorkOrder LIMIT 1];
        
        Test.startTest();
        List<WorkPlan> result = TFRController.getTFRRelatedWp(wo.Id);
        Test.stopTest();
    }

    @IsTest
    static void testUpdateWorkplan() {
        WorkPlan wp = [SELECT Id FROM WorkPlan LIMIT 1];
        wp.TFR_Required__c = true;
        
        Test.startTest();
        String result = TFRController.updateWorkplan(new List<WorkPlan>{wp});
        Test.stopTest();
    }
}