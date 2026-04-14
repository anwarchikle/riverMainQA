/**
* @description       : 
* @author            : ChangeMeIn@UserSettingsUnder.SFDoc
* @group             : 
* @last modified on  : 04-13-2026
* @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public with sharing class VehicleRecordSharing {
    
    private static final String ACCESS_LVL = 'Edit';  
    
    public static void createRecordVisibility(List<Vehicle> vehicleList){
        try{
            Set<Id> vehiclesCurrentOwner = new Set<Id>();
            Set<Id> assetIds = new Set<Id>();
            
            for(Vehicle v : vehicleList){
                if(v.CurrentOwnerId != null){
                    vehiclesCurrentOwner.add(v.CurrentOwnerId);
                }
                if(v.AssetId != null){
                    assetIds.add(v.AssetId);
                }
            }
            
            Map<Id, Id> accountToServiceCenterMap = new Map<Id, Id>();
            
            for(Account acc : [
                SELECT Id, Service_Center__c 
                FROM Account 
                WHERE Id IN :vehiclesCurrentOwner 
                AND Service_Center__c != null
            ]){
                accountToServiceCenterMap.put(acc.Id, acc.Service_Center__c);
            }
            
            Set<Id> serviceCenterIds = new Set<Id>(accountToServiceCenterMap.values());
            
            List<User> userList = [
                SELECT Id, Contact.AccountId ,Contact.Name
                FROM User 
                WHERE Contact.AccountId IN :serviceCenterIds 
            ];
            
            Set<Id> userIds = new Set<Id>();
            for(User u : userList){
                if(u.Contact.Name.contains('@SA') || u.Contact.Name.contains('@PDI')){
                    userIds.add(u.Id);
                }
                
            }
            
            System.debug('userIds===>'+userIds);
            
            List<AssetShare> shareList = new List<AssetShare>();
            
            for(Id assetId : assetIds){
                for(Id userId : userIds){
                    AssetShare shareRec = new AssetShare();
                    shareRec.AssetId = assetId;
                    shareRec.UserOrGroupId = userId;
                    shareRec.AssetAccessLevel = ACCESS_LVL;
                    shareRec.RowCause = Schema.AssetShare.RowCause.Manual;
                    shareList.add(shareRec);
                }
            }
            
            if(!shareList.isEmpty()){
                insert shareList;
            }
            System.debug('shareList====>'+shareList);//added by Aniket on 13/04/2026
            
        }catch(Exception e){
            System.debug('Error Occured===>'+e.getMessage()+' at Line Number===>'+e.getLineNumber());
        }
    }
}