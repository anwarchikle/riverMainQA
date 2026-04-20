/**
* @description       :
* @author            : ChangeMeIn@UserSettingsUnder.SFDoc
* @group             :
* @last modified on  : 03-18-2025
* @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
Trigger OrderTrigger on Order (before insert, after update, after insert, before update) {
    
    if (Trigger.isBefore && (Trigger.isInsert || Trigger.isUpdate)) {
        System.debug('Inside Order Insert or Updadte Trigger');
        OrderTriggerHandler.maintainOrderCounter(Trigger.new);
        NewOrderTriggerHandler.updateCityOnOrderFromPrefferedSeller(Trigger.new, Trigger.oldMap);
        System.debug('Inside Order Insert or Updadte Trigger');
    }
    
    if (Trigger.isBefore && Trigger.isInsert) {
        NewOrderTriggerHandler.updateOrderAddressFromAccount(Trigger.new);
    }
    
    if (Trigger.isBefore && Trigger.isUpdate) {
        NewOrderTriggerHandler.orderCannotBeCancelledIfTheStatusIsReadyForDelivery(Trigger.new, Trigger.oldMap);
        NewOrderTriggerHandler.throwErrorIfVRNisMissingWhenStageIsReadyForDelivery(Trigger.new, Trigger.oldMap);
        NewOrderTriggerHandler.throwErrorIfOrderIsGettingCancelledAfterReadyForDelivery(Trigger.new, Trigger.oldMap);
        NewOrderTriggerHandler.updateCancellationDate(Trigger.new, Trigger.oldMap);
        
        //NewOrderTriggerHandler.validateStatusChangeForOTCOrder(Trigger.new, Trigger.oldMap);commented by Aiket on 19/12/2025
        //NewOrderTriggerHandler.throwErrorIfOrderIsCancelledButReasonIsNotCaptured(Trigger.new, Trigger.oldMap);commented by Aniket on 19/12/2025
    }
    
    if (Trigger.isAfter && Trigger.isUpdate) {
        System.debug('Inside Orderrrrrrrrr Updadte Trigger');
        OrderTriggerHandler.handleOrderUpdate(Trigger.new, Trigger.oldMap);
        OrderTriggerHandler.createProductTransferForBackOrder(Trigger.oldMap, Trigger.newMap);
        OrderTriggerHandler.afterUpdate(Trigger.new, Trigger.oldMap);
        NewOrderTriggerHandler.onOrderCancelRemoveVehicleAndRemovePurchaseDateAndSoldDateInVehicle(Trigger.new, Trigger.oldMap);
        OrderTriggerHandler.sendWhatsAppAfterOrderCreation(Trigger.new, Trigger.oldMap);
        form22Controller.handleOrderUpdate(Trigger.new, Trigger.oldMap);
        NewOrderTriggerHandler.sendEmailAndAttachmentsToCustomerAfterVehicleDelivered(Trigger.new, Trigger.oldMap);//commented by Aniket on 04/02/2026
        NewOrderTriggerHandler.TaggingInvoicetoOrderProductWhenOrderStatusChangestoRTORegVehicleOrder(Trigger.new, Trigger.oldMap);
        NewOrderTriggerHandler.TaggingInvoicetoOrderProductWhenOrderStatusChangestoInvoiceGenerationOTCOrder(Trigger.new, Trigger.oldMap);
        NewOrderTriggerHandler.sendEamilToCustomerOnRTORegistration(Trigger.new, Trigger.oldMap);
        NewOrderTriggerHandler.updateVehicleOwnerOnStatusReadyForDelivery(Trigger.new, Trigger.oldMap);
        
        
        // OrderTriggerHandler.sendPDFAfterRTO(Trigger.new,Trigger.oldMap);
        
        // anwar uncommented the code 27/01/2026
        OrderTriggerHandler.processOrderMilestones(Trigger.new, Trigger.oldMap);
        
        // OrderTriggerHandler.sendWhatsAppAfterOrderCreation(Trigger.new);
        // added by Aniket on 05/03/2025 for Ew Integration
        // OrderTriggerHandler.afterUpdateForEWIntegration(Trigger.new, Trigger.oldMap);
        
        // for feedbacks
        OverallExpereinceController.generateFeedbackUrl(Trigger.new, Trigger.oldMap);
        OverallExpereinceController.sendWhatsAppMessageWithFeedbackUrl(Trigger.new, Trigger.oldMap, 'delivery_message_feedback');
        //commented by Ram 05/12/2025  not needed theres already a flow which is doing it  
        //NewOrderTriggerHandler.updateInvoiceDateOnVehicleAndSoldMileStone(Trigger.new, Trigger.oldMap);
        //NewOrderTriggerHandler.updateInvoiceDateOnVehicleAndSoldMileStone(Trigger.new, Trigger.oldMap);
        
        Trigger_Handler__mdt TriggerInstance = Trigger_Handler__mdt.getInstance('StatusUpdateOnWebsite_afterUpdate');
        if (TriggerInstance.isActive__c == true) {
            StatusUpdateOnWebsite.afterUpdate(Trigger.new, Trigger.oldMap); // added by Aniket on 02/07/2025
        }
        
        // OTC Sale Invoice
        OTCInvoicePdfGenerator.handleOrderUpdate(Trigger.new, Trigger.oldMap);
        
        for (Order o : Trigger.new) {
            if (o.Status == 'RTO Registration' && Trigger.oldMap.get(o.Id).Status != 'RTO Registration') {
                OrderTriggerHandler.sendPDFAfterRTO(Trigger.new, Trigger.oldMap);
                // OrderTriggerHandler.afterUpdateForEWIntegration(Trigger.new, Trigger.oldMap);
                OrderTriggerHandler.processOrderMilestones(Trigger.new, Trigger.oldMap);
                // OrderTriggerHandler.afterUpdateForEWIntegration(Trigger.new, Trigger.oldMap);
                break;
            }
        }
        
        OrderInvoiceGenerationOTCController.eWAndRSACallout(Trigger.new, Trigger.oldMap); // added by Aniket on 19/09/2025
        ExtendedWarrantyForVehicleOrder.punchOTCMethod(Trigger.new, Trigger.oldMap); // added by Aniket on 19/09/2025
        RSASubscriptionCreation.createSubscription(Trigger.new, Trigger.oldMap);// added by Aniket on 14/04/2026
        OrderStatusHandler.updateVehicle(Trigger.new, Trigger.oldMap);//add by anwar on 15/4/26 ---> vehicle current owner was not getting changed and now it is working
 
    }
    
    if (Trigger.isAfter && Trigger.isInsert) {
        // OrderTriggerHandler.sendWhatsAppAfterOrderCreation(Trigger.new);
    }
}