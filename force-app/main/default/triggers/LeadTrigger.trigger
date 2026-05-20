/**
* @description       : 
* @author            : ChangeMeIn@UserSettingsUnder.SFDoc
* @group             : 
* @last modified on  : 05-29-2025
* @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
trigger LeadTrigger on Lead (before Insert, after insert,after update,before update) {
    if(trigger.isafter && trigger.Isinsert){
        //LeadTriggerHandler.callQueableMethodForNewLead(Trigger.new);commented by Aniket
        String ApexClass = System.label.ApexClass;
        if(ApexClass == 'true'){
            //Commented this code on 8/4/26 sachethana asked to send all the lead to HQ Queue on Insert
            LeadTriggerHandler.checkLeadStatus(trigger.new); 
            
            //LeadTriggerHandler.LeadDuplicationLogic(trigger.new); 05/03/2026
            //LeadTriggerHandler.createTestRideIftheCreateTestRideCheckboxIsTicked(trigger.new); 
            //LeadTriggerHandler.convertLeadOnConversionIfTheBookRideIsChecked(trigger.new);
        }
        OzonetelLeadCreation.processLeadsForOzonetel(Trigger.new);//added by Aniket on 26/02/2026
    }
    if(Trigger.isAfter && Trigger.isUpdate){
        LeadTriggerHandler.callQueableMethodForAfterUpdate(Trigger.new,Trigger.oldMap);
        LeadTriggerHandler.callQueueableAfterRNR(Trigger.new,Trigger.oldMap);
        OzonetelSendWhatsaapMsg.sendClosedLostMsg(Trigger.new,Trigger.oldMap);
        LeadTriggerHandler.tagOppLineItem(Trigger.new,Trigger.oldMap);
        
        String labelvalue = System.Label.Feedback_Lead;
        if(labelvalue == 'true'){
            FeedbackResponseController.generateFeedbackUrl(Trigger.new, Trigger.oldMap);
            FeedbackResponseController.sendWhatsAppMessageWithFeedbackUrl(Trigger.new, Trigger.oldMap);    
        }
        if(LeadTriggerHandler.isFirstTime == true){
            LeadTriggerHandler.isFirstTime = false;
            LeadTriggerHandler.dontCreateDuplicateLead(Trigger.new);//commented by ANiket on 21/04/2026
        }
    }
    if(Trigger.isBefore && Trigger.isUpdate){
        System.debug('Lead Trigger Before Update');
        //LeadTriggerHandler.thresholdCallAttempt(Trigger.new,Trigger.oldMap);
        //LeadTriggerHandler.beforeConversionCheckAnyFollowIsOpendThenThrowError(Trigger.new,Trigger.oldMap);
        LeadTriggerHandler.phoneNumberValidation(Trigger.new);
        LeadTriggerHandler.updateLeadSourceForDMSUser(trigger.new, Trigger.oldMap);
        LeadTriggerHandler.pincodeIsMandatory(Trigger.new);
        
    }
    if(Trigger.IsBefore && Trigger.IsInsert){
        LeadTriggerHandler.updatePreferredSeller(Trigger.new);
        LeadTriggerHandler.phoneNumberValidation(Trigger.new);
        LeadTriggerHandler.updateLeadSourceForDMSUser(trigger.new,trigger.oldMap);
        LeadTriggerHandler.pincodeIsMandatory(Trigger.new);
        LeadTriggerHandler.sendAllTheLeadToQueue(Trigger.new);        
    }
}