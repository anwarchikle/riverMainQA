trigger TriggerOnVOR on VOR__c (before update , After Update) {
    if(trigger.isBefore && trigger.isUpdate){
        if(system.label.ActiveVORTrigger == 'True'){
            VORTriggerHelper.VORReasonDurationUpdate(trigger.new,Trigger.oldMap);       
        }
    }
     if(trigger.isBefore && trigger.isUpdate){
        if(system.label.ActiveVORTrigger == 'True'){
            VORReasonDurationHelper.VORReasonDurationUpdate(trigger.new,Trigger.oldMap);       
        }
    }

	//Added By Ram 11/12/25
    if(trigger.IsAfter && trigger.IsUpdate){
        VORReasonDurationHelper.SendEmailBasedOnReasons(Trigger.new, Trigger.oldMap);
    }
}