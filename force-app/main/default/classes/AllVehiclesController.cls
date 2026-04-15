public without sharing class AllVehiclesController {

    @AuraEnabled(cacheable=true)
    public static List<VehicleWrapper> getVehicles() {

        User u = [
                    SELECT AccountId, Account.Type
                    FROM User
                    WHERE Id = :UserInfo.getUserId()
                    LIMIT 1
                ];

                Id accountId = u.AccountId;
                String accountType = (u.Account != null) ? u.Account.Type : null;
                System.debug('Account Id ==>'+u.AccountId);

        List<Vehicle> allVehicles = [
            SELECT Id,
                   Name,
                   VehicleIdentificationNumber,
                   VehicleRegistrationNumber,
                   Status,
                   Purchased_Date__c,
                   CreatedDate,
                   VehicleDefinition.Name,
                   CurrentOwner.Name,
                   Dealer__r.Name,
                   CurrentOwner.Phone
            FROM Vehicle
            WHERE Dealer__c = :accountId
            ORDER BY CreatedDate DESC
        ];

        Set<Id> vehicleIds = new Set<Id>();
        for (Vehicle v : allVehicles) {
            vehicleIds.add(v.Id);
        }

        Map<Id, Boolean> vehicleSoldMap = new Map<Id, Boolean>();

        for (AssetMilestone am : [
            SELECT Id, Name, VehicleId
            FROM AssetMilestone
            WHERE VehicleId IN :vehicleIds
        ]) {
            if (am.Name != null && am.Name.toLowerCase().contains('sold')) {
                vehicleSoldMap.put(am.VehicleId, true);
            }
        }

        List<VehicleWrapper> result = new List<VehicleWrapper>();

        for (Vehicle v : allVehicles) {
            VehicleWrapper w = new VehicleWrapper();

            w.Id = v.Id;
            w.Name = v.Name;
            w.VehicleIdentificationNumber = v.VehicleIdentificationNumber;
            w.VehicleRegistrationNumber = v.VehicleRegistrationNumber;
            w.Status = v.Status;
            w.PurchasedDate = v.Purchased_Date__c;
            w.CreatedDate = v.CreatedDate;

            w.VehicleDefinitionName = (v.VehicleDefinition != null)
                ? v.VehicleDefinition.Name
                : '';
            w.CurrentOwnerName = (v.CurrentOwner != null)
                ? v.CurrentOwner.Name
                : '';

            w.DealerName = (v.Dealer__r != null)
                ? v.Dealer__r.Name
                : '';

            w.isSold = vehicleSoldMap.containsKey(v.Id);
            w.accountType = accountType;
            w.CurrentOwnerPhone = (v.CurrentOwner != null) 
                ? v.CurrentOwner.Phone 
                : '';

            result.add(w);
        }

        return result;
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