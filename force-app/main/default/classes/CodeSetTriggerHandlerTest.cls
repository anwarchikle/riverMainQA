@isTest
public class CodeSetTriggerHandlerTest {

    @isTest
    static void testUpdateLabourCodeDetails() {

        Test.startTest();

        // -------------------------------
        // STEP 1: Create WorkOrders
        // -------------------------------
        WorkOrder woActive = new WorkOrder(Status='In Progress');
        WorkOrder woCompleted = new WorkOrder(Status='Completed', Mode_Of_Payment__c = 'OTHERS');
        WorkOrder woCancelled = new WorkOrder(Status='Cancelled');
        insert new List<WorkOrder>{woActive, woCompleted, woCancelled};

        // -------------------------------
        // STEP 2: Create CodeSet records
        // -------------------------------
        CodeSet csPaid = new CodeSet(
            Name = 'tst3',
            Code = '35253',
            RR_Efforts_Hours__c = 2,
            RR_Efforts_Minutes__c = 30,
            RR_Labour_Charge__c = 100,
            Labour_Charges__c = 120,
            IGST_Percentage__c = 18,
            CGST_Percentage__c = 9,
            SGST_Percentage__c = 9
        );

        CodeSet csRiver = new CodeSet(
            Name = 'tst2',
            Code = '35256',
            RR_Efforts_Hours__c = 1,
            RR_Efforts_Minutes__c = 0,
            Labour_Charges__c = 150,
            IGST_Percentage__c = 12,
            CGST_Percentage__c = 6,
            SGST_Percentage__c = 6
        );

        CodeSet csExtended = new CodeSet(
            Name = 'tst1',
            Code = '35252',
            RR_Efforts_Hours__c = 3,
            RR_Efforts_Minutes__c = 30,
            Labour_Charges__c = 200,
            IGST_Percentage__c = 28,
            CGST_Percentage__c = 14,
            SGST_Percentage__c = 14
        );

        insert new List<CodeSet>{csPaid, csRiver, csExtended};

        // -------------------------------
        // STEP 3: Create WorkPlans linked to WorkOrders & CodeSets
        // -------------------------------
        List<WorkPlan> workPlans = new List<WorkPlan>{
            new WorkPlan(Name='wpPaid', RR_Labour_Code__c=csPaid.Id, WorkOrderId=woActive.Id, RR_Labour_Category__c='Paid'),
            new WorkPlan(Name='wpInsurance', RR_Labour_Code__c=csPaid.Id, WorkOrderId=woActive.Id, RR_Labour_Category__c='Insurance'),
            new WorkPlan(Name='wpRiverWarranty', RR_Labour_Code__c=csRiver.Id, WorkOrderId=woActive.Id, RR_Labour_Category__c='River Warranty'),
            new WorkPlan(Name='wpExtended', RR_Labour_Code__c=csExtended.Id, WorkOrderId=woActive.Id, RR_Labour_Category__c='EW(Extended Warranty)'),
            new WorkPlan(Name='wpGoodwill', RR_Labour_Code__c=csExtended.Id, WorkOrderId=woActive.Id, RR_Labour_Category__c='Goodwill Warranty'),
            new WorkPlan(Name='wpCompleted', RR_Labour_Code__c=csPaid.Id, WorkOrderId=woCompleted.Id, RR_Labour_Category__c='Paid'),
            new WorkPlan(Name='wpCancelled', RR_Labour_Code__c=csPaid.Id, WorkOrderId=woCancelled.Id, RR_Labour_Category__c='Insurance')
        };
        insert workPlans;

        // -------------------------------
        // STEP 4: Call handler for Insert Event (already covered)
        // -------------------------------
        CodeSetTriggerHandler.updateLabourCodeDetails(
            new List<CodeSet>{csPaid, csRiver, csExtended}
        );

        // -------------------------------
        // STEP 5: Update CodeSet records to simulate Update Event
        // -------------------------------
        csPaid.Labour_Charges__c = 130;
        csRiver.Labour_Charges__c = 160;
        csExtended.Labour_Charges__c = 210;
        update new List<CodeSet>{csPaid, csRiver, csExtended};

        // Call handler again to cover Update Event
        CodeSetTriggerHandler.updateLabourCodeDetails(
            new List<CodeSet>{csPaid, csRiver, csExtended}
        );

        Test.stopTest();

        // -------------------------------
        // STEP 6: Optional Re-query WorkPlans to assert updated values
        // -------------------------------
        workPlans = [SELECT Id, RR_Labour_Code__c FROM WorkPlan WHERE Id IN :workPlans];
    }
}