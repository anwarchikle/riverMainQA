// Code Block Added on 02-12-2025
trigger productItemTrigger on ProductItem (after insert, after update) {
	
     if(Trigger.isAfter && (Trigger.isInsert || Trigger.isUpdate)){
        RecordsSharingService.shareRecordsDynamically(Trigger.new);
    }
    
}