/**
 * @description       : 
 * @author            : Aniket Karmakar
 * @group             : 
 * @last modified on  : 04-02-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
trigger VehicleTrigger on Vehicle (before insert,after insert) {
     VehicleRecordSharing.createRecordVisibility(Trigger.new);
}