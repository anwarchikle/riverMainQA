public without sharing class claimQRGenratorController {
    
    @RemoteAction
    public static ClaimItem getOrderDetails(Id orderId) {
        try {
            ClaimItem ord = [Select Id,Claim.Name,Name,Quantity__c from ClaimItem WHERE Id = :orderId LIMIT 1];
            System.debug('OrderDtl ; ' + ord);
            return ord;
        } catch (Exception e) {
            System.debug('Error fetching order: ==>' + e.getMessage());
            System.debug('Error fetching order: ==>' + e.getLineNumber());
            return null;
        }
    }
}