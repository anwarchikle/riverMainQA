public class BulkCreateWarrantyPDF implements Queueable,Database.AllowsCallouts{
    
    private List<Id> batchIds;
    
    public BulkCreateWarrantyPDF(List<Id> batchIds) {
        this.batchIds = batchIds;
    }
    
    public void execute(QueueableContext context) {
        
        if (batchIds == null || batchIds.isEmpty()) {
            return;
        }
        
        Id currentBatchId = batchIds.remove(0);
        Create_Batch__c batch = [SELECT Id,(SELECT Id, (SELECT Id FROM ClaimItems) FROM Claims__r) FROM Create_Batch__c WHERE Id = :currentBatchId LIMIT 1];
        
        if (batch.Claims__r != null) {
            for (Claim claim : batch.Claims__r) {
                if (claim.ClaimItems == null) continue;
                for (ClaimItem ci : claim.ClaimItems) {
                    PageReference pdfPage = Page.WarrantyTagPdf;
                    pdfPage.getParameters().put('cid', ci.Id);
                    
                    Blob pdfBlob;
                    try {
                        pdfBlob = pdfPage.getContentAsPDF();
                    } catch (Exception e) {
                        System.debug('PDF failed for ClaimItem ' + ci.Id + ' : ' + e.getMessage());
                        continue;
                    }
                    
                    ContentVersion cv = new ContentVersion();
                    cv.Title = 'Warranty_Tag_' + ci.Id;
                    cv.PathOnClient = 'Warranty_Tag_' + ci.Id + '.pdf';
                    cv.VersionData = pdfBlob;
                    insert cv;
                    
                    ContentDocumentLink cdl = new ContentDocumentLink();
                    cdl.ContentDocumentId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
                    cdl.LinkedEntityId = batch.Id;
                    cdl.ShareType = 'V';
                    cdl.Visibility = 'AllUsers';
                    insert cdl;
                }
            }
        }
        
        if (!batchIds.isEmpty()) {
            System.enqueueJob(new BulkCreateWarrantyPDF(batchIds));
        }
    }
}