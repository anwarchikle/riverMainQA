// 02-12-2025
trigger ShipmentTrigger on Shipment (after insert, after update) {
  
    if(Trigger.isAfter && Trigger.isInsert){
        RecordsSharingService.shareRecordsDynamically(Trigger.new);
    }
    
    if(Trigger.isAfter && Trigger.isUpdate){
        RecordsSharingService.shareRecordsDynamically(Trigger.new);
    }
}