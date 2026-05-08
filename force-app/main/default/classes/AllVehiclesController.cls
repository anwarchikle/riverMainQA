/**
* @author Ram Kumar
* @email ram.k@utilitarianlabs.com
* @create date 2026-04-30 
* @modify date 
* @desc [All vehicle Cusotm component for DMS]
*/
public without sharing class AllVehiclesController {
    
    @AuraEnabled(cacheable=true)
    public static List<VehicleWrapper> getVehicles(
        Integer pageSize,
        Datetime lastCreatedDate,
        String searchKey,
        String filterType
    ) {
        try {
            User u = [
                SELECT Contact.AccountId, Contact.Account.Type
                FROM User
                WHERE Id = :UserInfo.getUserId()
                LIMIT 1
            ];
            
            Id accountId = (u.Contact != null) ? u.Contact.AccountId : null;
            String accountType = (u.Contact != null && u.Contact.Account != null)
                ? u.Contact.Account.Type
                : null;
            
            if (accountId == null) {
                return new List<VehicleWrapper>();
            }
            
            String baseQuery = 'SELECT Id, Name, VehicleIdentificationNumber, VehicleRegistrationNumber, Status, Purchased_Date__c, CreatedDate, VehicleDefinition.Name, CurrentOwner.Name, Dealer__r.Name, CurrentOwner.Phone FROM Vehicle WHERE ';
            
            if (accountType == 'Service Center') {
                baseQuery += 'Id != null';
            } else {
                baseQuery += 'Dealer__c = :accountId';
            }
            if (lastCreatedDate != null) {
                baseQuery += ' AND CreatedDate < :lastCreatedDate';
            }
            
            if (String.isNotBlank(searchKey)) {
                String searchPattern = '%' + searchKey + '%';
                baseQuery += ' AND (VehicleIdentificationNumber LIKE :searchPattern ' +
                    'OR VehicleRegistrationNumber LIKE :searchPattern ' +
                    'OR CurrentOwner.Phone LIKE :searchPattern)';
            }
            
            baseQuery += ' ORDER BY CreatedDate DESC LIMIT :pageSize';
            
            List<Vehicle> vehicles = Database.query(baseQuery);
            
            Set<Id> vehicleIds = new Set<Id>();
            for (Vehicle v : vehicles) {
                vehicleIds.add(v.Id);
            }
            
            Map<Id, Boolean> vehicleSoldMap = new Map<Id, Boolean>();
            
            for (AssetMilestone am : [
                SELECT VehicleId, Name
                FROM AssetMilestone
                WHERE VehicleId IN :vehicleIds
            ]) {
                if (am.Name != null && am.Name.toLowerCase().contains('sold')) {
                    vehicleSoldMap.put(am.VehicleId, true);
                }
            }
            
            List<VehicleWrapper> temp = new List<VehicleWrapper>();
            
            for (Vehicle v : vehicles) {
                VehicleWrapper w = new VehicleWrapper();
                
                w.Id = v.Id;
                w.Name = v.Name;
                w.VehicleIdentificationNumber = v.VehicleIdentificationNumber;
                w.VehicleRegistrationNumber = v.VehicleRegistrationNumber;
                w.Status = v.Status;
                w.PurchasedDate = v.Purchased_Date__c;
                w.CreatedDate = v.CreatedDate;
                
                w.VehicleDefinitionName = (v.VehicleDefinition != null) ? v.VehicleDefinition.Name : '';
                w.CurrentOwnerName = (v.CurrentOwner != null) ? v.CurrentOwner.Name : '';
                w.DealerName = (v.Dealer__r != null) ? v.Dealer__r.Name : '';
                w.CurrentOwnerPhone = (v.CurrentOwner != null) ? v.CurrentOwner.Phone : '';
                
                w.isSold = vehicleSoldMap.containsKey(v.Id);
                w.accountType = accountType;
                
                temp.add(w);
            }
            List<VehicleWrapper> result = new List<VehicleWrapper>();
            
            if (accountType == 'Service Center') {
                for (VehicleWrapper v : temp) {
                    if (v.isSold) result.add(v);
                }
            } else {
                if (filterType == 'sold') {
                    for (VehicleWrapper v : temp) {
                        if (v.isSold) result.add(v);
                    }
                } else if (filterType == 'unsold') {
                    for (VehicleWrapper v : temp) {
                        if (!v.isSold) result.add(v);
                    }
                } else {
                    result = temp;
                }
            }
            
            return result;
        }catch (Exception e) {
            System.debug('Error in getVehicles: ' + e.getMessage());
            throw new AuraHandledException('Error fetching vehicles: ' + e.getMessage());
        }
    }
    
    public class VehicleWrapper {
        @AuraEnabled public Id Id;
        @AuraEnabled public String Name;
        @AuraEnabled public String VehicleIdentificationNumber;
        @AuraEnabled public String VehicleRegistrationNumber;
        @AuraEnabled public String Status;
        @AuraEnabled public Date PurchasedDate;
        @AuraEnabled public Datetime CreatedDate;
        @AuraEnabled public String VehicleDefinitionName;
        @AuraEnabled public String CurrentOwnerName;
        @AuraEnabled public String DealerName;
        @AuraEnabled public String accountType;
        @AuraEnabled public String CurrentOwnerPhone;
        @AuraEnabled public Boolean isSold;
    }
}