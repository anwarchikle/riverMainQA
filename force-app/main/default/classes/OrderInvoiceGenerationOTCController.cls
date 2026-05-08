/**
* @description       : 
* @author            : Aniket Karmakar
* @group             : 
* @last modified on  : 04-29-2026
* @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public without sharing class OrderInvoiceGenerationOTCController {
    public static void eWAndRSACallout(List<Order> newOrderList,Map<Id,Order> oldOrderMap) {
        System.debug('RSA Method Is Called By Aniket');
        Id otcRecordTypeId = Schema.SObjectType.Order.getRecordTypeInfosByName().get('OTC').getRecordTypeId();
        System.debug('eWAndRSAAfterOTC List==>'+newOrderList);
        try{

            System.debug('SOQL Used (Start): ' + Limits.getQueries());
            System.debug('SOQL Limit (Start): ' + Limits.getLimitQueries());

            Set<Id> orderIds = new Set<Id>();
            Set<Id> vehicleIds = new Set<Id>();
            Map<Id,wrapperForEWIntegration> mapWhenAssignedVehicle = new Map<Id,wrapperForEWIntegration>();
            List<Id> orderIdsToProcessWhenAssignedVehicle = new List<Id>();
            if(!newOrderList.isEmpty()){
                for(Order o : newOrderList){
                    if(o.RecordTypeId != otcRecordTypeId){
                        return;
                    }
                    if(o.RecordTypeId == otcRecordTypeId && o.Assigned_Vehicle__c != null && o.Status == 'Invoice Generation' && o.Status != oldOrderMap.get(o.Id).Status){
                        orderIds.add(o.Id);
                        vehicleIds.add(o.Assigned_Vehicle__c);
                    }
                }
            }
            System.debug('orderIds==>'+orderIds);
            System.debug('vehicleIds==>'+vehicleIds);
            
            Map<Id, Vehicle> vehicleMap = new Map<Id, Vehicle>();
            if (!vehicleIds.isEmpty()) {
                for (Vehicle v : [SELECT Id, Purchased_Date__c, ChassisNumber, Name,VehicleIdentificationNumber, RR_Battery_Number__c, EngineNumber, Charger_PC_Number__c, Account__c, Account__r.Center_Code__c,CurrentOwnerId,CurrentOwner.Center_Code__c, CreatedDate,Dealer__r.Center_Code__c
                                  FROM Vehicle WHERE Id IN :vehicleIds]) {
                                      vehicleMap.put(v.Id, v);
                                  }
            }
            System.debug('vehicleMap==>'+vehicleMap);
            Set<Id> orderIdsToGetOrderList = new Set<Id>();
            List<Order> orderListForRSA = new List<Order>();
            Set<Id> orderIdsForEW = new Set<Id>();
            List<OrderItem> ordeProductList = [Select Id,Type__c,Product2Id,Product2.Name,OrderId,Product2.ProductCode from OrderItem WHERE OrderId IN:orderIds];
            System.debug('Order Product List==>'+ordeProductList);
            Map<Id,String> orderToSKUMap = new Map<Id,String>();
            if(!ordeProductList.isEmpty()){
                for(OrderItem oi : ordeProductList){
                    
                    if(oi.Type__c == 'Accessories'){
                        if(oi.Product2.ProductCode.startsWith('RV-EW')){
                            orderIdsForEW.add(oi.OrderId);
                            orderToSKUMap.put(oi.OrderId,oi.Product2.ProductCode);
                        }
                    }
                }
                System.debug('orderToSKUMap===>'+orderToSKUMap);
               
                List<Order> finalOrderListForEW = [select id,Assigned_Vehicle__c,Assigned_Vehicle__r.VehicleIdentificationNumber,Dealer__r.Type,Dealer__r.Service_Center__r.Type
                                                   ,Dealer__r.Center_Code__c,Dealer__r.Store_Type__c,Dealer__r.Service_Center__r.Store_Type__c,Dealer__r.Service_Center__r.Center_Code__c,Assigned_Vehicle__r.VehicleRegistrationNumber,Account.Name, Account.Phone,Assigned_Vehicle__r.PDI_Status_Pass__c,Assigned_Vehicle__r.CurrentOwner.Name,Assigned_Vehicle__r.CurrentOwner.Phone,Assigned_Vehicle__r.CurrentOwner.Email__c from Order where Id IN:orderIdsForEW];
                
                System.debug('finalOrderListForEW==>'+finalOrderListForEW);
                String ewPlan;
                if(!finalOrderListForEW.isEmpty()){
                    for (Order order : finalOrderListForEW) {
                        if (order.Assigned_Vehicle__c != null && vehicleMap.containsKey(order.Assigned_Vehicle__c) && order.Assigned_Vehicle__r.PDI_Status_Pass__c == true) {
                            Vehicle v = vehicleMap.get(order.Assigned_Vehicle__c);

                            String prductSKU = orderToSKUMap.get(order.Id);
                            System.debug('prductSKU===>'+prductSKU);
                            if(prductSKU == 'RV-EW-1'|| prductSKU == 'RV-EW-2' || prductSKU == 'RV-EW-3'){
                                ewPlan = '5 Years or 50,000Kms';
                            }
                            if(prductSKU == 'RV-EW-4'|| prductSKU == 'RV-EW-5' || prductSKU == 'RV-EW-6' || prductSKU == 'RV-EW-7'){
                                ewPlan = '8 Years or 80,000Kms';
                            }
                            
                            wrapperForEWIntegration w = new wrapperForEWIntegration();
                            w.vehicleId = v.Id;
                            // w.dealerCode = v.Dealer__r.Center_Code__c !=null ? v.Dealer__r.Center_Code__c : '';
                            //w.dealerCode = order.Dealer__r.Center_Code__c !=null ? order.Dealer__r.Center_Code__c : '';
                            w.dealerCode = order.Dealer__r.Type=='Dealer' && order.Dealer__r.Store_Type__c == 'DODO' && order.Dealer__r.Service_Center__r.Type=='Service Center' && order.Dealer__r.Service_Center__r.Store_Type__c =='DODO' ? order.Dealer__r.Service_center__r.Center_Code__c : order.Dealer__r.Type=='Dealer' && order.Dealer__r.Store_Type__c == 'COCO' && order.Dealer__r.Service_Center__r.Type=='Service Center' && order.Dealer__r.Service_Center__r.Store_Type__c =='COCO' ? order.Dealer__r.Center_Code__c : order.Dealer__r.Type=='Dealer' && order.Dealer__r.Store_Type__c =='DODO' && order.Dealer__r.Service_Center__r.Type=='Service Center' && order.Dealer__r.Service_Center__r.Store_Type__c=='COCO' ? order.Dealer__r.Center_Code__c : order.Dealer__r.Center_Code__c;
                            w.purchaseDate = v.Purchased_Date__c != null ? v.Purchased_Date__c : null;
                            w.chassisNumber = v.VehicleIdentificationNumber != null ? v.VehicleIdentificationNumber :'';
                            w.model = v.Name != null ? v.Name :'';
                            w.battery = v.RR_Battery_Number__c != null ? v.RR_Battery_Number__c : '';
                            w.engineNumber = v.EngineNumber != null ? v.EngineNumber : '';
                            w.charger = v.Charger_PC_Number__c != null ? v.Charger_PC_Number__c : '';
                            w.productSKU = orderToSKUMap.get(order.Id) != null ? orderToSKUMap.get(order.Id) : 'SKU Not Found';
                            w.ewPlan = ewPlan;
                            w.customerName = String.IsNotBlank(order.Assigned_Vehicle__r.CurrentOwner.Name) ? order.Assigned_Vehicle__r.CurrentOwner.Name : 'Not Found';
                            w.customerPhone = String.IsNotBlank(order.Assigned_Vehicle__r.CurrentOwner.Phone) ? order.Assigned_Vehicle__r.CurrentOwner.Phone : 'Not Found';
                            w.customerEmail = String.IsNotBlank(order.Assigned_Vehicle__r.CurrentOwner.Email__c) ? order.Assigned_Vehicle__r.CurrentOwner.Email__c : 'Not Found';
                            orderIdsToProcessWhenAssignedVehicle.add(order.Id);
                            mapWhenAssignedVehicle.put(order.Id, w);
                        }
                    }
                    System.debug('orderIdsToProcessWhenAssignedVehicle==>'+orderIdsToProcessWhenAssignedVehicle);
                }
                if(!orderIdsToProcessWhenAssignedVehicle.isEmpty()){
                    System.enqueueJob(new QueueableForOTCEWIntegration(orderIdsToProcessWhenAssignedVehicle,mapWhenAssignedVehicle));
                }
               System.debug('SOQL Used (End): ' + Limits.getQueries());
                 System.debug('SOQL Limit (End): ' + Limits.getLimitQueries());
               
                
            }
        }
        catch(Exception e){
            System.debug('Error Occured==>'+e.getMessage());
            System.debug('Error Line Number Is ==>'+e.getLineNumber());
        }
    }
    public class wrapperForEWIntegration{
        public Id vehicleId{get;set;}
        public String dealerCode{get;set;}
        public Date purchaseDate{get;set;}
        public String chassisNumber{get;set;}
        public String model{get;set;}
        public String battery{get;set;}
        public String engineNumber{get;set;}
        public String charger{get;set;}
        //public String soldFrom{get;set;}
        public String productSKU{get;set;}
        public String ewPlan{get;set;}
        public String customerName{get;set;}
        public String customerPhone{get;set;}
        public String customerEmail{get;set;}
        
    }
    public static void testMethodCoverage(){
        
    }
}