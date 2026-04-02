trigger TriggerOnCodeSet on CodeSet (before insert, After Update) {
	
    
    if(Trigger.IsAfter && Trigger.IsUpdate){
        CodeSetTriggerHandler.UpdateLabourCodeDetails(Trigger.New);
    }
}