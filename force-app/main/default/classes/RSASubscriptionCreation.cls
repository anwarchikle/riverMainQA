/**
 * @description       : 
 * @author            : Aniket Karmakar
 * @group             : 
 * @last modified on  : 04-15-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public without sharing class RSASubscriptionCreation {
    public static void createSubscription(List<Order> newOrderList, Map<Id,Order> oldOrderMap){
          Boolean rsa_exists = false;
        try{
            Set<Id> orderIds = new Set<Id>();
            for(Order o : newOrderList){
                if(o.Status == 'RTO Registration' && oldOrderMap.get(o.Id).Status != 'RTO Registration'){
                   orderIds.add(o.Id);
                }
            }
            if(orderIds.isEmpty()){
                return;
            }
            List<OrderItem> orderProductList = [SELECT Id,Product2Id,Product2.ProductCode,OrderId FROM OrderItem WHERE OrderId IN:orderIds];
            System.debug('orderProductList===>'+orderProductList);
            for(OrderItem oi : orderProductList){
                if(oi.Product2.ProductCode == 'RSA-G2'){
                    rsa_exists = true;
                    break;
                }
            }
            if(rsa_exists == false){
                return;
            }

            Map<Id,rsaWrapper> rsaWrapperInstance = new Map<Id,rsaWrapper>();
            List<Id> orderIdsForQueueable = new List<Id>();
            
            List<Order> enrichedOrders = [SELECT Id,Account.Name, Account.Phone,Assigned_Vehicle__r.VehicleIdentificationNumber,Assigned_Vehicle__r.RSA_Activation__c,Assigned_Vehicle__r.VehicleRegistrationNumber FROM Order WHERE Id IN :orderIds];
            for(Order o : enrichedOrders){
                if(o.Assigned_Vehicle__r.RSA_Activation__c == false){

                     rsaWrapper wrap = new rsaWrapper(); 

                    wrap.orderId = o.Id;
                    wrap.customerName = (o.Account != null) ? o.Account.Name : null;
                    wrap.customerPhone = (o.Account != null) ? o.Account.Phone : null;
                    wrap.vin = o.Assigned_Vehicle__r.VehicleIdentificationNumber;
                    wrap.vrn = o.Assigned_Vehicle__r.VehicleRegistrationNumber;

                    rsaWrapperInstance.put(o.Id, wrap); 
                    orderIdsForQueueable.add(o.Id);
                }
            }
            System.debug('rsaWrapperInstance===>'+rsaWrapperInstance);
            System.debug('orderIdsForQueueable===>'+orderIdsForQueueable);
            if(!orderIdsForQueueable.isEmpty()){
                System.enqueueJob(new RSASubscriptionCreationQueueable(orderIdsForQueueable,rsaWrapperInstance));
            }


        }catch(Exception e){
            System.debug('Error Occured===>'+e.getMessage()+' at line number ===> '+e.getLineNumber());
            System.debug('I need to Commmit one change');
        }
    }
    public class rsaWrapper{
        public Id orderId{get;set;}
        public String customerName{get; set;}
        public String customerPhone{get; set;}
        public String vin{get;set;}
        public String vrn{get;set;}

    }
}