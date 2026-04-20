/**
* @description       : Update Labour COde Until Job Card is Completed or Cancelled
* @author            : Ram Kumar
* @group             : 
* @Created On        : 03/12/2025
* @last modified on  : 
* @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public class CodeSetTriggerHandler {
    
    public static void updateLabourCodeDetails(List<CodeSet> newRecords) {
        try {
            System.debug('START updateLabourCodeDetails');
            System.debug('Input Records => ' + newRecords);
            
            if (newRecords == null || newRecords.isEmpty()) {
                System.debug('EXIT: newRecords is empty');
                return;
            }
            
            Set<Id> codeSetIds = new Set<Id>();
            Map<Id, CodeSet> codeSetMap = new Map<Id, CodeSet>();
            
            for (CodeSet cs : newRecords) {
                if (cs != null && cs.Id != null) {
                    codeSetIds.add(cs.Id);
                    codeSetMap.put(cs.Id, cs);
                }
            }
            
            System.debug('Collected CodeSet IDs => ' + codeSetIds);
            
            if (codeSetIds.isEmpty()) {
                System.debug('EXIT: No valid CodeSet IDs');
                return;
            }
            
            List<WorkPlan> workPlans = [
                SELECT Id, RR_Labour_Code__c, WorkOrderId, Duration_Hour__c,
                RR_Labour_Category__c, CGST__c, Global_labour_Charges_New__c,
                IGST__c, Labour_Calculation_New__c, Labour_Charge_CodeSet_New__c,
                SGST__c, Tax_Code_Set__c, Total_Labour_Cost_New__c
                FROM WorkPlan
                WHERE RR_Labour_Code__c IN :codeSetIds
            ];
            
            System.debug('Fetched WorkPlans => ' + workPlans);
            
            if (workPlans.isEmpty()) {
                System.debug('EXIT: No WorkPlans found');
                return;
            }
            
            Set<Id> workOrderIds = new Set<Id>();
            
            for (WorkPlan wp : workPlans) {
                if (wp != null && wp.WorkOrderId != null) {
                    workOrderIds.add(wp.WorkOrderId);
                }
            }
            
            System.debug('Collected WorkOrder IDs => ' + workOrderIds);
            
            Map<Id, WorkOrder> workOrderMap = new Map<Id, WorkOrder>();
            
            if (!workOrderIds.isEmpty()) {
                workOrderMap = new Map<Id, WorkOrder>(
                    [
                        SELECT Id, Status
                        FROM WorkOrder
                        WHERE Id IN :workOrderIds AND Status NOT IN ('Completed','Canceled')
                    ]
                );
            }
            
            System.debug('Fetched WorkOrders => ' + workOrderMap);
            
            List<WorkPlan> workPlansToUpdate = new List<WorkPlan>();
            
            for (WorkPlan wp : workPlans) {
                System.debug('Processing WorkPlan => ' + wp);
                
                if (wp == null) continue;
                
                CodeSet cs = codeSetMap.get(wp.RR_Labour_Code__c);
                if (cs == null) {
                    System.debug('No matching CodeSet for WorkPlan => ' + wp.Id);
                    continue;
                }
                
                if (wp.WorkOrderId == null) {
                    System.debug('WorkPlan missing WorkOrder => ' + wp.Id);
                    continue;
                }
                
                WorkOrder wo = workOrderMap.get(wp.WorkOrderId);
                
                if (wo == null) {
                    System.debug('WorkOrder not found for WorkPlan => ' + wp.Id);
                    continue;
                }
                
                System.debug('WorkOrder Status => ' + wo.Status);
                
                if (wo.Status == null ||
                    wo.Status.equalsIgnoreCase('Completed') ||
                    wo.Status.equalsIgnoreCase('Cancelled')) {
                        System.debug('Skipping WorkPlan due to WorkOrder status => ' + wp.Id);
                        continue;
                    }
                
                wp.Duration_Hour__c = cs.RR_Efforts_Hours__c;
                
                String category = wp.RR_Labour_Category__c != null ? wp.RR_Labour_Category__c.trim() : '';
                
                Decimal hours = cs.RR_Efforts_Hours__c != null ? cs.RR_Efforts_Hours__c : 0;
                Decimal minutes = cs.RR_Efforts_Minutes__c != null ? cs.RR_Efforts_Minutes__c : 0;
                Decimal igstPerc = cs.IGST_Percentage__c != null ? cs.IGST_Percentage__c : 0;
                
                if (category.equalsIgnoreCase('Paid') || category.equalsIgnoreCase('Insurance')) {
                    
                    wp.CGST__c = cs.CGST_Percentage__c;
                    wp.Global_labour_Charges_New__c = cs.RR_Labour_Charge__c;
                    wp.IGST__c = cs.IGST_Percentage__c;
                    wp.SGST__c = cs.SGST_Percentage__c;
                    wp.Tax_Code_Set__c = cs.IGST_Percentage__c;
                    wp.Labour_Charge_CodeSet_New__c = cs.RR_Labour_Charge__c;
                    wp.Total_Labour_Cost_New__c = cs.Total_Labour_Cost__c;
                    
                    wp.Labour_Calculation_New__c =
                        (cs.RR_Labour_Charge__c * hours) +
                        ((minutes / 60) * (igstPerc / 100));
                }
                
                else if (category.equalsIgnoreCase('River Warranty')) {
                    
                    wp.CGST__c = cs.CGST_Percentage__c;
                    wp.IGST__c = cs.IGST_Percentage__c;
                    wp.SGST__c = cs.SGST_Percentage__c;
                    wp.Tax_Code_Set__c = cs.IGST_Percentage__c;
                    wp.Labour_Charge_CodeSet_New__c = cs.RR_Labour_Charge__c;
                    
                    Decimal labourChargeWarranty = cs.Labour_Charges__c != null ? cs.Labour_Charges__c : 0;
                    Decimal totalWarranty = cs.Total_Labour_Charges_Warranty__c != null ? cs.Total_Labour_Charges_Warranty__c : 0;
                    
                    wp.Global_labour_Charges_New__c = labourChargeWarranty;
                    wp.Total_Labour_Cost_New__c = totalWarranty;
                    
                    wp.Labour_Calculation_New__c =
                        (labourChargeWarranty * hours) +
                        ((minutes / 60) * (igstPerc / 100));
                }
                
                else if (category.equalsIgnoreCase('EW(Extended Warranty)') || category.equalsIgnoreCase('Goodwill Warranty')) {
                    
                    wp.CGST__c = cs.CGST_Percentage__c;
                    wp.IGST__c = cs.IGST_Percentage__c;
                    wp.SGST__c = cs.SGST_Percentage__c;
                    wp.Tax_Code_Set__c = cs.IGST_Percentage__c;
                    wp.Labour_Charge_CodeSet_New__c = cs.RR_Labour_Charge__c;
                    
                    Decimal labourChargeWarranty = cs.Labour_Charges__c != null ? cs.Labour_Charges__c : 0;
                    Decimal totallabourCost = cs.Total_Labour_Cost__c != null ? cs.Total_Labour_Cost__c : 0;
                    
                    wp.Global_labour_Charges_New__c = labourChargeWarranty;
                    wp.Total_Labour_Cost_New__c = totallabourCost;
                    
                    wp.Labour_Calculation_New__c =
                        (labourChargeWarranty * hours) +
                        ((minutes / 60) * (igstPerc / 100));
                }
                
                workPlansToUpdate.add(wp);
                System.debug('Prepared WorkPlan for update => ' + wp);
            }
            
            System.debug('WorkPlans to update => ' + workPlansToUpdate);
            
            if (!workPlansToUpdate.isEmpty()) {
                update workPlansToUpdate;
                System.debug('Updated WorkPlans successfully');
            } else {
                System.debug('No WorkPlans required update');
            }
            
            System.debug('END updateLabourCodeDetails');
            
        } catch (Exception e) {
            System.debug('ERROR => ' + e.getMessage() + ' | LINE: ' + e.getLineNumber());
        }
    }

}