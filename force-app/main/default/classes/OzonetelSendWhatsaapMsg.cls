public class OzonetelSendWhatsaapMsg {
    public static void sendOzonetelMsgOnTestCreation(List<Test_Drive__c> listOfTestDrive){
        try{
            List<Test_Drive__c> listOfValidTD = new List<Test_Drive__c>();
            
            for(Test_Drive__c td : listOfTestDrive){
                if((td.Test_Drive_Status__c == 'Scheduled' || td.Test_Drive_Status__c == 'New') && (td.Lead__c != null || td.Opportunity__c != null)){
                    listOfValidTD.add(td);
                }
            }
            
            if(!listOfValidTD.isEmpty()){
                System.enqueueJob(new OzonetelMessageOnTD_Scheduled(listOfValidTD));//Message Manager Done for this 
            }
            
        }catch(Exception e){
            System.debug('Error => ' + e.getMessage() + ' Line => ' + e.getLineNumber());
        }
    }
    
    public static void sendOzonetelMsgOnFollowUpType_IVR(List<Follow_Up__c> listOfFollowUp){
        try{
            List<Follow_Up__c> listOfValidFU = new List<Follow_Up__c>();
            
            for(Follow_Up__c followRec : listOfFollowUp){
                if(followRec.FollowUpType__c == 'IVR' || followRec.FollowUpType__c == 'Customer requested for follow-up'){
                    listOfValidFU.add(followRec);
                }
            }
            
            if(!listOfValidFU.isEmpty()){
                System.enqueueJob(new OzonetelMessageOnFollowUp_IVR(listOfValidFU));
            }
            
        }catch(Exception e){
            System.debug('Error => ' + e.getMessage() + ' Line => ' + e.getLineNumber());
        }
    }
    
    public static void sendClosedLostMsg(List<Lead> leadList, Map<Id, Lead> oldMap){
        try{
            List<Lead> validLeads = new List<Lead>();
            
            for(Lead l : leadList){
                Lead oldRec = oldMap.get(l.Id);
                
                if(l.Status == 'Close lost' && oldRec.Status != 'Close lost' && l.Phone != null){
                    validLeads.add(l);
                }
            }
            
            if(!validLeads.isEmpty()){
                System.enqueueJob(new OzonetelLeadClosedLostQueue(validLeads));
            }
            
        }catch(Exception e){
            System.debug('Error => ' + e.getMessage() + ' Line => ' + e.getLineNumber());
        }
    }
    
    public static void sendWhatsaapMsgIfCustomerCouldNotConnectWithAgent(List<Follow_Up__c> listOfFollowUp){
        try{
            List<Follow_Up__c> listOfValidFU = new List<Follow_Up__c>();
            
            for(Follow_Up__c followRec : listOfFollowUp){
                if(followRec.FollowUpType__c == 'CNC'){
                    listOfValidFU.add(followRec);
                }
            }
            
            if(!listOfValidFU.isEmpty()){
                System.enqueueJob(new OzonetelMessageOnFollowUp_CNC(listOfValidFU));
            }
            
        }catch(Exception e){
            System.debug('Error => ' + e.getMessage() + ' Line => ' + e.getLineNumber());
        }
    }
    
    public static void sendOzonetelMsgOnRideTypeToHTR(List<Test_Drive__c> listOfTestDrive,Map<Id, Test_Drive__c> oldMap){
        try{
            List<Test_Drive__c> listOfValidTD = new List<Test_Drive__c>();
            
            for(Test_Drive__c td : listOfTestDrive){
                if(td.Ride_Type__c == 'HTR' && oldMap.get(td.Id).Ride_Type__c != td.Ride_Type__c && (td.Lead__c != null || td.Opportunity__c != null)){
                    listOfValidTD.add(td);
                }
            }
            
            if(!listOfValidTD.isEmpty()){
                System.enqueueJob(new OzonetelHTRQueue(listOfValidTD));
            }
            
        }catch(Exception e){
            System.debug('Error => ' + e.getMessage() + ' Line => ' + e.getLineNumber());
        }
    }
    
}