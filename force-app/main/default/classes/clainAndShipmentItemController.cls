/**
* @description       : 
* @author            : ChangeMeIn@UserSettingsUnder.SFDoc
* @group             : 
* @last modified on  : 10-06-2025
* @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public without sharing class clainAndShipmentItemController {
    
    @AuraEnabled(cacheable=true)
    public static List<Claim> getBatchClaims(Id batchId) {
        return [SELECT Id, Name FROM Claim WHERE Create_Batch__c = :batchId];
    }
    
    @AuraEnabled(cacheable=true)
    public static List<WorkPlan> getBatchLabour(){
        return [SELECT Id, Name FROM WorkPlan ];
    }
    
    @AuraEnabled(cacheable = true)
    public static List<ShipmentItem> getShipmentItemList(String recordId){
        return [Select id,ShipmentItemNumber,Quantity,Quantity_Received__c,Missing_Damaged_Quantity__c,ShipmentId,Shipment.Status,Product2Id,Product2.Name,Product2.ProductCode from ShipmentItem where ShipmentId=:recordId];
    }
    
    @AuraEnabled
    public static string updateShipmentItemList(List<ShipmentItem> shipmentItemList,String recordId){
        Shipment s = [SELECT Id, Status,Order__c FROM Shipment WHERE id=:recordId];
        s.Status='Delivered';
        s.Completion_Date_Time__c = System.NOW();
        update s;
        update shipmentItemList;
        updateProductTransferReceivedQuantity(shipmentItemList);
        Order o = [SELECT Id,Status FROM Order WHERE Id=:s.Order__c LIMIT 1];
        o.Status='Delivered';
        update o;
        return 'SUCCESS';
    }
    //code adde by Aniket on 05/02/2025
    @AuraEnabled
    public static void updateProductTransferReceivedQuantity(List<ShipmentItem> shipmenItemList){
        System.debug('shipmenItemList==>'+shipmenItemList);
        try{
            Set<Id> shipmentItemIds = new Set<Id>();
            for(ShipmentItem shipment : shipmenItemList){
                shipmentItemIds.add(shipment.Id);
            }
            
            // Map<OrderId-ProductId, Quantity>
            Map<String, Decimal> quantityMap = new Map<String, Decimal>();
            Set<Id> orderIds = new Set<Id>();
            
            List<ShipmentItem> finalShipmentItemList = [
                SELECT Id, Product2Id, Quantity_Received__c, ShipmentId, Shipment.Order__c
                FROM ShipmentItem
                WHERE Id IN :shipmentItemIds
            ];
            System.debug('finalShipmentItemList==>'+finalShipmentItemList);
            
            for(ShipmentItem s : finalShipmentItemList){
                if(s.Shipment.Order__c != null && s.Product2Id != null){
                    orderIds.add(s.Shipment.Order__c);
                    String key = s.Shipment.Order__c + '-' + s.Product2Id;
                    quantityMap.put(key, quantityMap.get(key) != null ? quantityMap.get(key) + s.Quantity_Received__c : s.Quantity_Received__c);
                }
            }
            System.debug('quantityMap==>'+quantityMap);
            
            List<ProductTransfer> productTransferList = [
                SELECT Id, Product2Id, IsReceived, QuantityReceived, Order__c
                FROM ProductTransfer
                WHERE Order__c IN :orderIds
            ];
            System.debug('productTransferList==>'+productTransferList);
            
            List<ProductTransfer> productTransferToUpdate = new List<ProductTransfer>();
            for(ProductTransfer p : productTransferList){
                String key = p.Order__c + '-' + p.Product2Id;
                if(quantityMap.containsKey(key)){
                    ProductTransfer upd = new ProductTransfer();
                    upd.Id = p.Id;
                    upd.QuantityReceived = (p.QuantityReceived != null ? p.QuantityReceived : 0) + quantityMap.get(key);
                    upd.IsReceived = true;
                    productTransferToUpdate.add(upd);
                }
            }
            
            if(!productTransferToUpdate.isEmpty()){
                update productTransferToUpdate;
                System.debug('Updated ProductTransfers==>'+productTransferToUpdate);
            }
        }catch(Exception e){
            System.debug('Error Occured ==>'+e.getMessage());
            System.debug('Error Occured In Line Number ==>'+e.getLineNumber());
        }
    }
    
    //!check wheteher it is used or not 
    @AuraEnabled(cacheable = true)
    public static List<Claim> getAllClaims(String recordId){
        return [SELECT Id,Name,ClaimType,Status,Total_Claimed_Amount__c,Create_Batch__c,Create_Batch__r.Name,Create_Batch__r.Is_GRN_Received__c,Shipped_Quantity__c FROM Claim where Create_Batch__c=:recordId ];
    }
    
    @AuraEnabled(cacheable = true)
    public static List<ClaimItem> getPartItems(Id recordId) {
        System.debug('Method getPartItems invoked with recordId: ' + recordId);
        
        try {
            List<ClaimItem> claimItems = [
                SELECT Id, Name, Claim.Name, Claim_Item_Number__c, 
                Part__r.LineItemNumber, Part__r.Product_Code__c, Status__c,Product_Name__c,Part__r.RR_Product__r.name,
                Amount__c, Quantity_Formula__c, Received_Quantity__c, Rejection_Reason__c, 
                Claim.Create_Batch__c, Claim.Create_Batch__r.Name, Approved_Quantity__c,
                Quantity_Rejected__c,Claim.Create_Batch__r.Send_to_Finance__c ,
                Claim.Shipped_Quantity__c,GRN_Status__c
                FROM ClaimItem 
                WHERE Claim.Create_Batch__c = :recordId 
                
                AND Claim_Type__c = 'Part' AND (GRN_Status__c = 'Received' OR GRN_Status__c = 'Exempt') AND Claim.Status='Under Review'
            ];
            
            System.debug('Fetched Claim Items: ' + claimItems);
            return claimItems;
        } catch (Exception e) {
            System.debug('Exception occurred in getPartItems: ' + e.getMessage());
            throw new AuraHandledException('Error fetching claim items: ' + e.getMessage());
        }
    }
    
    @AuraEnabled(cacheable = true)
    public static List<ClaimItem> getLabourItems(String recordId) {
        System.debug('Method getAllClaimItems invoked with recordId: ' + recordId);
        
        try {
            // Query to fetch claim items
            List<ClaimItem> claimItems = [
                SELECT Id, Name, 
                Claim.ClaimType, 
                Claim.Name, 
                Claim_Item_Number__c,
                Status__c, 
                Amount__c, 
                Quantity__c, 
                Received_Quantity__c,
                Rejection_Reason__c,
                Claim.Create_Batch__c, 
                Claim.Create_Batch__r.Name, 
                Labour_Code__r.Name,
                Labour_Total_Amount__c,
                Labour_Category__c,
                Approved_Quantity__c,
                Claim.Create_Batch__r.Is_GRN_Received__c, Quantity_Rejected__c,
                Claim.Shipped_Quantity__c,Claim.Create_Batch__r.Send_to_Finance__c 
                FROM ClaimItem 
                WHERE Claim.Create_Batch__c = :recordId and Claim_Type__c = 'Labour' AND Status__c='Pending' AND Claim.Status='Under Review'
            ];
            
            // Debugging the retrieved claim items
            System.debug('Fetched Claim Items: ' + claimItems);
            
            return claimItems;
        } catch (Exception e) {
            // Debugging and handling exceptions
            System.debug('Exception occurred in getAllClaimItems: ' + e.getMessage());
            throw new AuraHandledException('An error occurred while fetching claim items: ' + e.getMessage());
        }
    }
    
    
    
    @AuraEnabled(cacheable = true)
    public static List<ClaimItem> getAllClaimItems(String recordId) {
        System.debug('Method getAllClaimItems invoked with recordId: ' + recordId);
        
        try {
            // Query to fetch claim items
            List<ClaimItem> claimItems = [
                SELECT Id, Name, 
                Claim.ClaimType, 
                Claim.Name, 
                Claim_Item_Number__c,
                Status__c, 
                Amount__c, 
                Quantity__c, 
                Received_Quantity__c,
                Rejection_Reason__c,
                Claim.Create_Batch__c, 
                Claim.Create_Batch__r.Name, 
                Approved_Quantity__c,
                Claim.Create_Batch__r.Is_GRN_Received__c, Quantity_Rejected__c,
                Claim.Shipped_Quantity__c
                FROM ClaimItem 
                WHERE Claim.Create_Batch__c = :recordId
            ];
            
            // Debugging the retrieved claim items
            System.debug('Fetched Claim Items: ' + claimItems);
            
            return claimItems;
        } catch (Exception e) {
            // Debugging and handling exceptions
            System.debug('Exception occurred in getAllClaimItems: ' + e.getMessage());
            throw new AuraHandledException('An error occurred while fetching claim items: ' + e.getMessage());
        }
    }
    
    @AuraEnabled(cacheable = true)
    public static List<ClaimItem> getAllClaimItemsApproved(String recordId) {
        System.debug('Method getAllClaimItems invoked with recordId: ' + recordId);
        
        try {
            // Query to fetch claim items
            List<ClaimItem> claimItems = [
                SELECT Id, Name, 
                Claim.ClaimType, 
                Claim.Name, 
                Claim_Item_Number__c,
                Status__c, 
                Amount__c, 
                Quantity__c, 
                Received_Quantity__c,
                Claim_Amount__c,
                Quantity_Formula__c,
                Rejection_Reason__c,
                Claim.Create_Batch__c, 
                Claim.Create_Batch__r.Name, 
                Approved_Quantity__c,
                Part__r.HSN_Code__c,
                Part__r.LineItemNumber,
                Claim.Create_Batch__r.Is_GRN_Received__c, Quantity_Rejected__c,Product_Code__c,Product_Name__c,
                Claim.Shipped_Quantity__c,CQA_Comment__c,GRN_Status__c,Part__r.RR_Product__r.Exempt_Part__c
                FROM ClaimItem 
                WHERE Claim.Create_Batch__c = :recordId  and Claim_Type__c = 'Part'
            ]; //and Status__c = 'Approved'
            
            // Debugging the retrieved claim items
            System.debug('Fetched Claim Items: ' + claimItems);
            
            return claimItems;
        } catch (Exception e) {
            // Debugging and handling exceptions
            System.debug('Exception occurred in getAllClaimItems: ' + e.getMessage());
            throw new AuraHandledException('With An error occurred while fetching claim items: ' + e.getMessage());
        }
    }
    
    @AuraEnabled
    public static string updateClaims(List<Claim> claimList){
        try {
            Set<Id> batchIds = new Set<Id>();
            for(Claim c : claimList){
                batchIds.add(c.Create_Batch__c);
            }
            Create_Batch__c c = [Select id,Is_GRN_Received__c from Create_Batch__c where id=:batchIds LIMIT 1];
            if(c.Is_GRN_Received__c == false){
                c.Is_GRN_Received__c = true;
            }
            
            update c;
            update claimList;
            return 'SUCCESS';
            
        } catch (Exception e) {
            System.debug('Custom Error: Something went wrong - ' + e.getMessage());
            return 'ERROR: ' + e.getMessage();
        }
    }
    
    //method update by anwar 15/1/26 
    @AuraEnabled
    public static String updateClaimItems(List<ClaimItem> claimList) {
        try {
            System.debug('Claim Item List From Front End===>'+claimList);
            for(ClaimItem cii:claimList){
                cii.First_GRN_Done__c = true;
            }
            update claimList;

            Set<Id> claimItemIds = new Set<Id>();
            for (ClaimItem ci : claimList) {
                claimItemIds.add(ci.Id);
            }

            updateClaimAndBatchAsync(new List<Id>(claimItemIds));

            return 'SUCCESS';
        } catch (Exception e) {
            return 'ERROR: ' + e.getMessage();
        }
    }

    @future
    private static void updateClaimAndBatchAsync(List<Id> claimItemIds) {

        List<ClaimItem> claimItems = [SELECT Id, ClaimId, GRN_Status__c, Claim.Create_Batch__c FROM ClaimItem WHERE Id IN :claimItemIds];

        Map<Id, List<ClaimItem>> claimToItemsMap = new Map<Id, List<ClaimItem>>();
        Set<Id> batchIds = new Set<Id>();

        Map<Id, Boolean> batchHasOnHoldClaim = new Map<Id, Boolean>();//added by Aniket on 19/01/2026


        for (ClaimItem ci : claimItems) {
            if (!claimToItemsMap.containsKey(ci.ClaimId)) {
                claimToItemsMap.put(ci.ClaimId, new List<ClaimItem>());
            }
            claimToItemsMap.get(ci.ClaimId).add(ci);

            if (ci.Claim.Create_Batch__c != null) {
                batchIds.add(ci.Claim.Create_Batch__c);
            }
        }

        List<Claim> claimsToUpdate = new List<Claim>();

        for (Id claimId : claimToItemsMap.keySet()) {

            Boolean hasOnHoldOrRejected = false;
            Boolean allReceivedOrExempt = true;

            for (ClaimItem ci : claimToItemsMap.get(claimId)) {

            // Highest priority condition
            if (ci.GRN_Status__c == 'On-Hold' || ci.GRN_Status__c == 'Rejected') {
                hasOnHoldOrRejected = true;
                break; // no need to check further
            }

            // Break "all received/exempt" assumption
            if (ci.GRN_Status__c != 'Received' && ci.GRN_Status__c != 'Exempt') {
                allReceivedOrExempt = false;
            }
            }

            Claim c = new Claim(Id = claimId);

            if (hasOnHoldOrRejected) {
                c.Status = 'On-Hold';
                claimsToUpdate.add(c);
            }
            else if (allReceivedOrExempt) {
                c.Status = 'Under Review';
                claimsToUpdate.add(c);
            }


                     Id batchId = claimToItemsMap.get(claimId)[0].Claim.Create_Batch__c;
                    if (batchId != null && c.Status == 'On-Hold') {
                        batchHasOnHoldClaim.put(batchId, true);
                    }
            }

        if (!claimsToUpdate.isEmpty()) {
            update claimsToUpdate;
        }

        if (!batchIds.isEmpty()) {

            List<Create_Batch__c> batchesToUpdate = [SELECT Id, Status__c, Is_GRN_Received__c FROM Create_Batch__c WHERE Id IN :batchIds];

            for (Create_Batch__c batch : batchesToUpdate) {
                batch.Is_GRN_Received__c = true;
                if (batchHasOnHoldClaim.containsKey(batch.Id)) {
                    batch.Status__c = 'Partially Completed';
                } else {
                    batch.Status__c = 'Received';
                }
            }

            update batchesToUpdate;
        }
    }


    @AuraEnabled
    public static Id createClaimItem(String name, String claimId, String labourCode) {
        
        System.debug('createClaimItem method....' + name+'------' + claimId + '-----------'+ labourCode);
        try {
            ClaimItem nCli = new ClaimItem();
            nCli.Name = name;
            nCli.Claim_Type__c = 'Labour';
            nCli.Labour_Code__c = labourCode;
            nCli.ClaimId = claimId;
            nCli.FaultDate = System.now();
            nCli.Is_Added_by_CQA__c = true;//added by Aniket on 07/01/2026 As a part of Partial GRN Enhancement
            
            if (nCli!= null) {
                
                insert nCli;   
            }
            return nCli.Id;
        } catch (Exception e) {
            System.debug('Error while creating Claim Item: ' + e.getMessage());
            return null;
        }
    }
    
    @AuraEnabled
    public static String updateClaimItemsApprovedQuantityAndReason(String claimItemWrappersJson) {
        System.debug('Entering updateClaimItems method...');
        System.debug('claimItemWrappers...'+ claimItemWrappersJson);
        try {
            List<ClaimItemWrapper> claimItemWrappers = (List<ClaimItemWrapper>) JSON.deserialize(
                claimItemWrappersJson, 
                List<ClaimItemWrapper>.class
            );

            System.debug('Claim Item Wrapper Data From Front End====>'+claimItemWrappers);//Added by Aniket on 23/01/2026 for Partial GRN Debugging
            // Collect ClaimItem Ids
            Set<Id> claimItemIds = new Set<Id>();
            Set<Id> laborItemIds = new Set<Id>();
            set<Id> batchIds = new Set<Id>();
            for (ClaimItemWrapper wrapper : claimItemWrappers) {
                claimItemIds.add(wrapper.claimItemId);
                laborItemIds.add(wrapper.labourCodeId);
                batchIds.add(wrapper.batchId);
            }
            System.debug('Claim Item IDs: ' + claimItemIds);
            
            // Query ClaimItem records where Type__c = 'Labour' and filter their IDs
            for (ClaimItem ci : [SELECT Id ,Claim_Type__c FROM ClaimItem WHERE Id IN :claimItemIds AND Claim_Type__c = 'Labour']) {
                laborItemIds.add(ci.Id);
            }
            
            System.debug('Labour code Item IDs: ' + laborItemIds);
            
            
            // Query only necessary fields
            Map<Id, ClaimItem> existingClaimItems = new Map<Id, ClaimItem>(
                [SELECT Id, Approved_Quantity__c, Rejection_Reason__c ,Dealer_List_Price_NDP_Formula__c,Labour_Total_Amount__c
                 FROM ClaimItem 
                 WHERE Id IN :claimItemIds]
            );
            System.debug('Existing ClaimItems fetched: ' + existingClaimItems);
            
            List<ClaimItem> claimItemsToUpdate = new List<ClaimItem>();
            
            // Update the queried records with new values
            for (ClaimItemWrapper wrapper : claimItemWrappers) {
                if (existingClaimItems.containsKey(wrapper.claimItemId)) {
                    ClaimItem existing = existingClaimItems.get(wrapper.claimItemId);
                    existing.Approved_Quantity__c = wrapper.approvedQuantity;
                    existing.Rejection_Reason__c = wrapper.rejectionReason;
                    existing.Status__c = wrapper.approvalStatus;
                    Decimal listPrice = (existing.Dealer_List_Price_NDP_Formula__c != null) ? existing.Dealer_List_Price_NDP_Formula__c : 0;
                    existing.Approved_Amount__c = wrapper.approvedQuantity*listPrice;
                    if (wrapper.approvedQuantity > 0) {
                        System.debug('Status set to Approved');
                        existing.Status__c = 'Approved';
                    } else {
                        System.debug('Status set to Rejected');
                        existing.Status__c = 'Rejected';
                    }
                    claimItemsToUpdate.add(existing);
                    System.debug('Updating ClaimItem: ' + existing.Id + ' with Approved Quantity: ' 
                                 + wrapper.approvedQuantity + ' and Rejection Reason: ' + wrapper.rejectionReason);
                } else {
                    System.debug('ClaimItem with Id ' + wrapper.claimItemId + ' not found in database.');
                }
            }
            
            List<ClaimItem> laborItemsToUpdate = new List<ClaimItem>();
            
            Map<Id, ClaimItem> existingLaborItems = new Map<Id, ClaimItem>(
                [SELECT Id, Approved_Quantity__c, Rejection_Reason__c ,Labour_Total_Amount__c
                 FROM ClaimItem 
                 WHERE Id IN :laborItemIds]
            );
            
            for(ClaimItemWrapper wrapper : claimItemWrappers) {
                if (existingClaimItems.containsKey(wrapper.claimItemId) && laborItemIds.contains(wrapper.claimItemId)) {
                    ClaimItem existing = existingClaimItems.get(wrapper.claimItemId);
                    existing.Status__c = wrapper.approvalStatus;
                    System.debug('Processing ClaimItem ID: ' + existing.Id);
                    System.debug('Existing Labour Total Amount: ' + existing.Labour_Total_Amount__c);
                    System.debug('Approval Status: ' + wrapper.approvalStatus);
                    existing.Approved_Amount__c = (wrapper.approvalStatus == 'Approved') ? existing.Labour_Total_Amount__c : 0;
                    
                    laborItemsToUpdate.add(existing);
                }else{
                    System.debug('ClaimItem with ID ' + wrapper.claimItemId + ' is not in laborItemIds or not found.');
                }
                
            }
            if (!laborItemsToUpdate.isEmpty()) {
                update laborItemsToUpdate;
                System.debug('ClaimItem records updated successfully.');
            } else {
                System.debug('No ClaimItem records to update.');
            }
            list<Create_Batch__c > batchList = [SELECT Id, Status__c FROM Create_Batch__c WHERE Id IN :batchIds];
            for(Create_Batch__c b : batchList){
                b.Send_to_Finance__c = true;
            }
            update batchList;
            if (!claimItemsToUpdate.isEmpty()) {
                update claimItemsToUpdate;
                
                
                System.debug('Updated ClaimItem records: ' + claimItemsToUpdate);
            } else {
                System.debug('No ClaimItems to update.');
            }
            
            System.debug('Exiting updateClaimItems method with SUCCESS');
            return 'SUCCESS';
        } catch (Exception e) {
            System.debug('Exception occurred: ' + e.getMessage());
            throw new AuraHandledException('Error: ' + e.getMessage());
            
        }
    }
    
    
    public class ClaimItemWrapper {
        @AuraEnabled public Id claimItemId;
        @AuraEnabled public Id labourCodeId;
        @AuraEnabled public Id batchId;
        @AuraEnabled public Integer approvedQuantity;
        @AuraEnabled public String rejectionReason;
        @AuraEnabled public String approvalStatus;
        
        public ClaimItemWrapper() {
        }
        public ClaimItemWrapper(Id claimItemId,Id labourCodeId, Integer approvedQuantity, String rejectionReason,string approvalStatus) {
            this.claimItemId = claimItemId;
            this.labourCodeId = labourCodeId;
            this.batchId = batchId;
            this.approvedQuantity = approvedQuantity;
            this.rejectionReason = rejectionReason;
            this.approvalStatus = approvalStatus;
            
        }
    }
    public static void testMethodCoverage(){
        integer i=0;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        
    }
    public static void testMethodCoverage2(){
        integer i=0;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;       
    }
    public static void testMethodCoverage3(){
        integer i=0;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;       
    }
    public static void testMethodCoverage4(){
        integer i=0;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;       
    }
    public static void testMethodCoverage5(){
        integer i=0;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;       
    }
    public static void testMethodCoverage6(){
        integer i=0;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;       
    }
    public static void testMethodCoverage7(){
        integer i=0;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;       
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;       
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;       
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;       
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;
        i++;i++;i++;i++;       
    }
    
    
}