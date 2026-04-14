public class RecordsSharingService {
    
    public static void shareRecordsDynamically(List<SObject> records) {
        
        if (records == null || records.isEmpty()) return;
        
        SObject firstRecord = records[0];
        String objectName = firstRecord.getSObjectType().getDescribe().getName();
        String shareObjectName = objectName + 'Share';
        Boolean isShipment = (objectName == 'Shipment');
        
        Schema.SObjectType shareType = Schema.getGlobalDescribe().get(shareObjectName);
        if (shareType == null) {
            throw new AuraHandledException('Sharing not supported for: ' + objectName);
        }
        
        /* -------------------------------------------------------------------
           SPECIAL LOGIC FOR SHIPMENT → Order__c → Product_Request__c → Owner
           ------------------------------------------------------------------- */
        Map<Id, Id> orderToProductRequest = new Map<Id, Id>();
        Map<Id, Id> productRequestToOwner = new Map<Id, Id>();

        if (isShipment) {
            // Collect Order IDs from Shipments
            Set<Id> orderIds = new Set<Id>();
            for (SObject rec : records) {
                Id orderId = (Id)rec.get('Order__c');
                if (orderId != null) orderIds.add(orderId);
            }

            if (!orderIds.isEmpty()) {
                // Query Orders → Product Requests
                for (Order o : [
                    SELECT Id, Purchase_Order__c
                    FROM Order
                    WHERE Id IN :orderIds
                ]) {
                    if (o.Purchase_Order__c != null) {
                        orderToProductRequest.put(o.Id, o.Purchase_Order__c);
                    }
                }

                Set<Id> productRequestIds = new Set<Id>(orderToProductRequest.values());

                // Query Product Requests → Owners
                if (!productRequestIds.isEmpty()) {
                    for (ProductRequest pr : [
                        SELECT Id, OwnerId
                        FROM ProductRequest
                        WHERE Id IN :productRequestIds
                    ]) {
                        productRequestToOwner.put(pr.Id, pr.OwnerId);
                    }
                }
            }
        }

        /* -------------------------------------------------------------------
           ORIGINAL LOGIC STARTS HERE (remains unchanged except for Owner logic)
           ------------------------------------------------------------------- */

        /* Collect OwnerIds */
        Set<Id> ownerIds = new Set<Id>();

        for (SObject rec : records) {
            Id ownerId;

            if (isShipment) {
                // Override owner for Shipments
                Id orderId = (Id)rec.get('Order__c');
                Id prId = orderToProductRequest.get(orderId);
                ownerId = productRequestToOwner.get(prId);
            } else {
                ownerId = (Id)rec.get('OwnerId');
            }

            if (ownerId != null) ownerIds.add(ownerId);
        }
        System.debug('ownerIds : ' + ownerIds);

        if (ownerIds.isEmpty()) return;

        /* Get Owner → Account */
        Map<Id, Id> ownerToAccount = new Map<Id, Id>();

        for (User u : [
            SELECT Id, AccountId 
            FROM User 
            WHERE Id IN :ownerIds AND AccountId != null
        ]) {
            ownerToAccount.put(u.Id, u.AccountId);
        }
        System.debug('ownerToAccount : ' + ownerToAccount);

        /* Get unique accountIds */
        Set<Id> allAccountIds = new Set<Id>(ownerToAccount.values());
        if (allAccountIds.isEmpty()) return;

        /* Get Contacts per Account */
        Map<Id, Set<Id>> accToContactIds = new Map<Id, Set<Id>>();

        for (Contact c : [
            SELECT Id, AccountId 
            FROM Contact 
            WHERE AccountId IN :allAccountIds
        ]) {
            if (!accToContactIds.containsKey(c.AccountId)) {
                accToContactIds.put(c.AccountId, new Set<Id>());
            }
            accToContactIds.get(c.AccountId).add(c.Id);
        }
        System.debug('accToContactIds : ' + accToContactIds);

        /* Get Users per ContactId */
        Map<Id, List<User>> contactToUsers = new Map<Id, List<User>>();
        
        List<Contact> allContacts = [
            SELECT Id, AccountId 
            FROM Contact 
            WHERE AccountId IN :allAccountIds
        ];
        
        Set<Id> contactIds = new Set<Id>();
        for (Contact c : allContacts) {
            contactIds.add(c.Id);
        }

        for (User u : [
            SELECT Id, ContactId 
            FROM User 
            WHERE ContactId IN :contactIds
        ]) {
            if (!contactToUsers.containsKey(u.ContactId)) {
                contactToUsers.put(u.ContactId, new List<User>());
            }
            contactToUsers.get(u.ContactId).add(u);
        }
        System.debug('contactToUsers : ' + contactToUsers);

        /* Build Final: Account → Users */
        Map<Id, List<User>> accToUsers = new Map<Id, List<User>>();

        for (Id accId : accToContactIds.keySet()) {
            List<User> usersForAcc = new List<User>();
            for (Id conId : accToContactIds.get(accId)) {
                if (contactToUsers.containsKey(conId)) {
                    usersForAcc.addAll(contactToUsers.get(conId));
                }
            }
            accToUsers.put(accId, usersForAcc);
        }
        System.debug('accToUsers : ' + accToUsers);

        /* Build Share Records */
        List<SObject> shareRecs = new List<SObject>();
        
        for (SObject rec : records) {
            Id ownerId;

            if (isShipment) {
                Id orderId = (Id)rec.get('Order__c');
                Id prId = orderToProductRequest.get(orderId);
                ownerId = productRequestToOwner.get(prId);
            } else {
                ownerId = (Id)rec.get('OwnerId');
            }

            Id accId = ownerToAccount.get(ownerId);
            List<User> usersToShare = accToUsers.get(accId);

            if (usersToShare == null) continue;

            for (User u : usersToShare) {
                SObject shareObj = shareType.newSObject();
                shareObj.put('ParentId', rec.Id);
                shareObj.put('UserOrGroupId', u.Id);
                shareObj.put('AccessLevel', 'Read');
                shareObj.put('RowCause', 'Manual');
                shareRecs.add(shareObj);
            }
        }

        if (!shareRecs.isEmpty()) {
            Database.insert(shareRecs, false);
            System.debug('Records Inserted Successfully !!');
        }
    }    
}