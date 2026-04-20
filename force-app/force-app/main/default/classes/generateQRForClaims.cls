public class generateQRForClaims implements Database.Batchable<sObject>, Database.AllowsCallouts, Database.Stateful {
    
    private List<ClaimItem> ClaimItemToProcess;
    private Map<Id, String> ClaimItemIdToUrlMap;
    
    public generateQRForClaims(List<Id> claimItemIds) {
        this.ClaimItemToProcess = new List<ClaimItem>();
        this.ClaimItemIdToUrlMap = new Map<Id, String>();
        
        String siteBaseUrl = Label.New_Site_Base_URL; 
        String vfPageName = 'ClaimQRGenrator';
        
        for (ClaimItem ord : [Select Id,Claim.Name,Name,Quantity__c from ClaimItem  WHERE Id IN :claimItemIds]) {
            String fullUrl = siteBaseUrl + '/' + vfPageName + '?id=' + ord.Id;
            ClaimItemIdToUrlMap.put(ord.Id, fullUrl);
            ClaimItemToProcess.add(ord); 
        }
    }
    
    public Iterable<ClaimItem> start(Database.BatchableContext BC) {
        return ClaimItemToProcess;
    }
    
    public void execute(Database.BatchableContext BC, List<ClaimItem> scope) {
        try {
            System.debug('Processing batch with ' + scope.size() + ' orders');
            
            for (ClaimItem ord : scope) {
                try {
                    generateAndStoreQRCode(ord);
                    //processedOrderIds.add(ord.Id);
                } catch (Exception e) {
                    System.debug('Error processing order ' + ord.Id + ': ' + e.getMessage());
                    ExceptionHelper.createExceptionLog(e);
                }
            }
            
        } catch (Exception batchEx) {
            System.debug('Exception in batch execute: ' + batchEx.getMessage());
            ExceptionHelper.createExceptionLog(batchEx);
        }
    }
    
    public void finish(Database.BatchableContext BC) {
        
    }
    
    private void generateAndStoreQRCode(ClaimItem ord) {
        try {
            System.debug('Starting QR code generation for order: ' + ord.Id);
            
            String data = ClaimItemIdToUrlMap.get(ord.Id);
            System.debug('Data to encode in QR: ' + data);
            
            Integer xsize = 170;
            Integer ysize = 170;
            
            String qrApiUrl = System.Label.QRCodeBaseURL 
                + EncodingUtil.urlEncode(data, 'UTF-8') 
                + '&size=' + ysize + 'x' + xsize + '&format=png';
            
            Http http = new Http();
            HttpRequest request = new HttpRequest();
            request.setEndpoint(qrApiUrl);
            request.setMethod('GET');
            request.setTimeout(120000);
            
            HttpResponse response = http.send(request);
            System.debug('QR API response status: ' + response.getStatusCode());
            
            if (response.getStatusCode() == 200) {
                Blob qrCodeBlob = response.getBodyAsBlob();
                System.debug('QR code image blob size: ' + qrCodeBlob.size());
                
                Attachment qrAttachment = new Attachment();
                qrAttachment.ParentId = ord.Id;
                qrAttachment.Name = 'Temp_QRCode_ ' + ord.Id + ' ' + '.png';
                qrAttachment.Body = qrCodeBlob;
                qrAttachment.ContentType = 'image/png';
                
                insert qrAttachment;
                System.debug('Temporary QR attachment inserted: ' + qrAttachment.Name);
                
                // System.enqueueJob(new GatePassPDFQueueableDelayed(ord.Id, qrAttachment.Id), 1);
                
            } else {
                System.debug('Failed to get QR code from API. Status: ' + response.getStatusCode());
                throw new CalloutException('QR API call failed with status: ' + response.getStatusCode());
            }
        } catch (Exception e) {
            System.debug('Exception in generateAndStoreQRCode for order ' + ord.Id + ': ' + e.getMessage());
            throw e;
        }
    }
}