/**
 * @description       : 
 * @author            : Aniket Karmakar
 * @group             : 
 * @last modified on  : 12-18-2025
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public without sharing class VehicleOrderCancellationController {
    @AuraEnabled
    public static userAndOrderDetails checkIfDMSUser(Id userId,String orderId){
        try{
            String dmsProfl = System.label.DMS_Profile_Id;

            User u = [SELECT Id,ProfileId FROM User WHERE Id=:userId LIMIT 1];
            System.debug('Retrieved User Is====>'+u);

            Order o = [SELECT Id,Status FROM Order WHERE Id=:orderId LIMIT 1];
            System.debug('Order==>'+o);

            userAndOrderDetails detail = new userAndOrderDetails();
            detail.isDMSUser = u.ProfileId == dmsProfl ? true : false;
            detail.currentOrderStatus = o.Status;


            return detail;
            

        }catch(Exception e){
            System.debug('Error Occured==>'+e.getMessage()+' at Line Number==>'+e.getLineNumber());
            return null;
        }
         
    }
    @AuraEnabled
    public static String cancelTheOrder(Id recordId,String reason){
        try{
            Order o;
            List<Order> orderList = [SELECT Id,Status,Reason_for_Cancellation__c FROM Order WHERE Id=:recordId LIMIT 1];
            System.debug('orderList==>'+orderList);
            if(!orderList.isEmpty()){
                o = orderList[0];
                o.Status='Order Cancelled';
                o.Reason_for_Cancellation__c=reason;
                o.Assigned_Vehicle__c=null;
                update o;

                return 'SUCCESS';
            }
            return 'NO_Order';

        }catch(Exception e){
            System.debug('Error Occured ==>'+e.getMessage()+' at Line Number '+e.getLineNumber());
            return 'ERROR';
        }
    }
    @AuraEnabled
    public static String approvalForOrderCancellation(String reason,String orderId){
        try {
            Order o;
            List<Order> orderList = [SELECT Id,Status,Reason_for_Cancellation__c FROM Order WHERE Id=:orderId LIMIT 1];
            System.debug('orderList==>'+orderList);
            
            User u = [SELECT Id,ManagerId FROM User WHERE Id =:UserInfo.getUserId() LIMIT 1];
            if(!orderList.isEmpty()){
                o = orderList[0];
                o.Reason_for_Cancellation__c=reason;
                o.Status='Cancellation Requested';
                update o;
                
                System.debug('Updated Order==>'+o);
                
                System.debug('Approval Process Started');

                Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
                req.setObjectId(o.Id);
                req.setSubmitterId(UserInfo.getUserId());
                req.setComments('Cancellation approval requested');
                req.setProcessDefinitionNameOrId('Order_Cancellation_Approval');
                req.setNextApproverIds(new Id[] { u.ManagerId });
                req.setSkipEntryCriteria(true);

                Approval.ProcessResult result = Approval.process(req);
                
                System.debug('result===>'+result);
                System.debug('Approval Process Ended');

                return result.isSuccess() ? 'SUCCESS' : 'APPROVAL_FAILED';

                //return 'SUCCESS';
            }
            return 'NOT_SUCCESS';
        
            
        } catch (Exception e) {
            System.debug('Error Occured==>'+e.getMessage()+' at Line Number ==>'+e.getLineNumber());
            return 'ERROR';
        }
    }
    public class userAndOrderDetails{
        @AuraEnabled public Boolean isDMSUser;
        @AuraEnabled public String currentOrderStatus;
    }
}