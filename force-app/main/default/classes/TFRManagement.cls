public without sharing class TFRManagement {
    
    @AuraEnabled(cacheable=true)
    public static List<Failure_Code__c> getFailureCodes() {
        return [
            SELECT Id, Name, Batch_Size__c, Sample_Collected__c, Is_Active__c, 
            TFR_Part_Effect__c, TFR_Part_Effect__r.Product__r.Name, 
            TFR_Part_Effect__r.Product__r.ProductCode, TFR_Labour_Effect__c,
            TFR_Labour_Effect__r.Code_Set__r.Name, TFR_Labour_Effect__r.Code_Set__r.Code,
            VIN_Cut_off__c, VIN_Cut_off__r.Is_Active__c, VIN_Cut_off__r.VIN_Start__c,
            CreatedBy.Name, CreatedDate, FPV_Validation__c, Type__c
            FROM Failure_Code__c
            WHERE (TFR_Part_Effect__c != NULL OR TFR_Labour_Effect__c != NULL)
            ORDER BY CreatedDate DESC
            LIMIT 1000
        ];
    }
    
    @AuraEnabled
    public static void deleteFailureCode(Id recordId) {
        delete [SELECT Id FROM Failure_Code__c WHERE Id = :recordId];
    }
    
   
    
    @AuraEnabled
    public static TFRValidationResult checkTFRValidation(String VINno, String FailureCodeId) {
        System.debug('==== checkTFRValidation START ====');
        System.debug('Input VINno: ' + VINno);
        System.debug('Input FailureCodeId: ' + FailureCodeId);
        
        try {
            // Fetch Failure Code details
            Failure_Code__c fc = [
                SELECT Id, Name, Is_Active__c, TFR_Part_Effect__c,
                TFR_Part_Effect__r.TFR__r.VIN_Start__c,
                VIN_Cut_off_No__c,
                TFR_Part_Effect__r.Product__r.ProductCode,
                Status__c
                FROM Failure_Code__c
                WHERE Id = :FailureCodeId
                LIMIT 1
            ];
            
            System.debug('Fetched Failure Code: ' + fc);
            
            // Case 1: If VIN not provided → Only check Failure Code status
            if (String.isBlank(VINno)) {
                Boolean isTFRApplicable = (fc.Status__c != 'TFR Completed');
                System.debug('VIN blank → TFR Applicable: ' + isTFRApplicable);
                
                return new TFRValidationResult(
                    isTFRApplicable,
                    false,
                    fc.Is_Active__c ? 'Active failure code' : 'Inactive failure code'
                );
            }
            
            // Case 2: VIN provided → Compare with cutoff
            String vinCutoff = fc.VIN_Cut_off_No__c;
            System.debug('VIN Cutoff: ' + vinCutoff);
            
            if (vinCutoff != null) {
                VINCutOffManagement.ComparisonResult result =
                    VINCutOffManagement.compareVINFormat(vinCutoff, VINno);
                
                System.debug('VIN Comparison Result: ' + result);
                
                // VIN after cutoff? (resultCode = 1)
                Boolean isPostVinCutoff = (result.isSuccess && result.resultCode == 1);
                System.debug('Is VIN Post Cutoff? ' + isPostVinCutoff);
                
                // TFR applicable if NOT completed and VIN is after cutoff
                Boolean isTFRApplicable =
                    (fc.Status__c != 'TFR Completed') && isPostVinCutoff;
                
                System.debug('Final TFR Applicable: ' + isTFRApplicable);
                
                return new TFRValidationResult(isTFRApplicable, isPostVinCutoff, result.message);
            }
            
            // Case 3: No VIN cutoff defined
            System.debug('No VIN cutoff available for Failure Code');
            
            Boolean tfrApplicable = (fc.Status__c != 'TFR Completed');
            return new TFRValidationResult(
                tfrApplicable,
                false,
                'No VIN cutoff defined for this failure code'
            );
            
        } catch (Exception e) {
            System.debug('❌ ERROR at line ' + e.getLineNumber() + ': ' + e.getMessage());
            return new TFRValidationResult(false, false, 'Error: ' + e.getMessage());
        }
    }
    
    
    public class TFRValidationResult {
        @AuraEnabled public Boolean isTFRApplicable;
        @AuraEnabled public Boolean isPostVinCuttoff;
        @AuraEnabled public String message;
        
        public TFRValidationResult(Boolean applicable, Boolean postCutoff, String msg) {
            isTFRApplicable = applicable;
            isPostVinCuttoff = postCutoff;
            message = msg;
        }
    }
    
    @AuraEnabled
    public static actionPlanWrapper VeripartWithActionWithPlanApex(String workOrderId) {
        try {
            actionPlanWrapper prepareData = new actionPlanWrapper();
            Set<String> allAPTids = new Set<String>();
            
            List<ActionPlan> ins = [SELECT Id, Name, To_be_Completed_in_JC__c, 
                                    ActionPlanTemplateVersion.Name, Field_Fix__r.Action_Plan_Template__c
                                    FROM ActionPlan
                                    WHERE Job_Card__c = :workOrderId
                                    AND To_be_Completed_in_JC__c = false];
            
            for (ActionPlan aps : ins) {
                allAPTids.add(aps.Field_Fix__r.Action_Plan_Template__c);
            }
            
            List<Required_Labour__c> RequiredLabours = [SELECT Id, Code_Set__c 
                                                        FROM Required_Labour__c 
                                                        WHERE Action_Plan_Template__c IN :allAPTids];
            
            List<Required_Product__c> RequiredProducts = [SELECT Id, Product__c 
                                                          FROM Required_Product__c 
                                                          WHERE Action_Plan_Template__c IN :allAPTids];
            
            prepareData.RequiredLabours = RequiredLabours;
            prepareData.RequiredProducts = RequiredProducts;
            return prepareData;
        } catch (Exception ex) {
            throw new AuraHandledException('Error in VeripartWithActionWithPlanApex: ' + ex.getMessage());
        }
    }
    
    public class actionPlanWrapper {
        @AuraEnabled public List<Required_Labour__c> RequiredLabours;
        @AuraEnabled public List<Required_Product__c> RequiredProducts;
    }
    
    
    public static void addSampleSizeONjcCloser(List<Id> closedJcIds) {
        
        if (closedJcIds == null || closedJcIds.isEmpty()) {
            return;
        }
        
        // Step 1: Collect Failure_Code__c IDs
        Set<Id> failureCodeIds = new Set<Id>();
        for (TFR_Sample__c sample : [
            SELECT Failure_Code__c 
            FROM TFR_Sample__c 
            WHERE Job_Card__c IN :closedJcIds 
            AND Failure_Code__c != null
        ]) {
            failureCodeIds.add(sample.Failure_Code__c);
        }
        
        if (failureCodeIds.isEmpty()) {
            return;
        }
        
        // Step 2: Fetch Failure_Code__c records
        List<Failure_Code__c> failureCodes = [
            SELECT Id, Name, Sample_Collected__c, Batch_Size__c, Status__c
            FROM Failure_Code__c
            WHERE Id IN :failureCodeIds
        ];
        
        // Step 3: Update logic BEFORE async DML
        for (Failure_Code__c fc : failureCodes) {
            
            fc.Sample_Collected__c = 
                (fc.Sample_Collected__c == null ? 0 : fc.Sample_Collected__c) + 1;
            
            fc.Status__c = 'Started';
            
            if (fc.Batch_Size__c != null && fc.Sample_Collected__c >= fc.Batch_Size__c) {
                fc.Status__c = 'TFR Completed';
            }
        }
        
        // 🚀 Step 4: Queueable DML
        System.enqueueJob(new DmlAsyncJob(failureCodes));
    }
    
    /**
* INNER Queueable Class (No new Apex class file)
*/
    public class DmlAsyncJob implements Queueable {
        private List<Failure_Code__c> fcList;
        
        public DmlAsyncJob(List<Failure_Code__c> fcList) {
            this.fcList = fcList;
        }
        
        public void execute(QueueableContext qc) {
            if (!fcList.isEmpty()) {
                update fcList;
            }
        }
    }
    
    
    
}