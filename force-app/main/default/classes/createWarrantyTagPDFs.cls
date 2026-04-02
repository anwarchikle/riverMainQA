public class createWarrantyTagPDFs {
    
    public class InputVariable{
        @InvocableVariable(required=true)
        Public List<String> listOfRecordIds;
    }
    
    @InvocableMethod(label='CreateWarrantyPDFs' description='Create warranty tag PDFs for selected batches')
    public static void getRecordIds(List<InputVariable> inputVariables) {
        
        List<Id> batchIds = new List<Id>();
        batchIds.addAll(inputVariables.get(0).listOfRecordIds);
        
        System.enqueueJob(new BulkCreateWarrantyPDF(batchIds));
    }
    
    
}