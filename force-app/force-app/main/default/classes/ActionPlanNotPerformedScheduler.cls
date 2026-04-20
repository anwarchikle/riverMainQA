/**
* @author Ram Kumar
* @email ram.k@utilitarianlabs.com
* @create date 12-02-2026
* @modify date 12-02-2026
* @desc [Send Weekly VINs to ASM where Field Fix is not Performed]
*/

global class ActionPlanNotPerformedScheduler 
implements Database.Batchable<SObject>, Schedulable, Database.Stateful {

    global Map<Id, List<String>> managerToRows = new Map<Id, List<String>>();
    global Map<Id, String> managerEmailMap = new Map<Id, String>();

    global Database.QueryLocator start(Database.BatchableContext bc) {
        try {
            System.debug('Batch Start');
            return Database.getQueryLocator([ 
                SELECT Id, To_be_Completed_in_JC__c, TargetId, Field_Fix__r.Name 
                FROM ActionPlan 
                WHERE To_be_Completed_in_JC__c = false 
                AND TargetId != null
            ]);
        } catch (Exception e) {
            System.debug('Error in start method: ' + e.getMessage());
            throw new AuraHandledException('Error in start method: ' + e.getMessage());
        }
    }

    global void execute(Database.BatchableContext bc, List<ActionPlan> scope) {
        try {
            System.debug('Execute called with scope size: ' + scope.size());
            System.debug('Execute called scope : ' + scope);

            Set<Id> vehicleIds = new Set<Id>();
            for (ActionPlan ap : scope) {
                if (ap.TargetId != null) {
                    vehicleIds.add(ap.TargetId);
                }
            }

            if (vehicleIds.isEmpty()) {
                System.debug('No Vehicle Ids found');
                return;
            }

            Map<Id, Vehicle> vehicleMap = new Map<Id, Vehicle>(
                [SELECT Id, VehicleIdentificationNumber, CurrentOwnerId 
                 FROM Vehicle 
                 WHERE Id IN :vehicleIds]
            );

            System.debug('Vehicles fetched: ' + vehicleMap);

            Set<Id> accountIds = new Set<Id>();
            for (Vehicle v : vehicleMap.values()) {
                if (v.CurrentOwnerId != null) {
                    accountIds.add(v.CurrentOwnerId);
                }
            }

            if (accountIds.isEmpty()) {
                System.debug('No Account Ids found');
                return;
            }

            Map<Id, Contact> contactMap = new Map<Id, Contact>(
                [SELECT Id, AccountId 
                 FROM Contact 
                 WHERE AccountId IN :accountIds]
            );

            if (contactMap.isEmpty()) {
                System.debug('No Contacts found');
                return;
            }

            Map<Id, Id> contactToAccount = new Map<Id, Id>();
            for (Contact c : contactMap.values()) {
                contactToAccount.put(c.Id, c.AccountId);
            }
            System.debug('contactToAccount ==>'+contactToAccount);

            List<User> users = [
                SELECT Id, ContactId, ManagerId, Manager.Email 
                FROM User 
                WHERE ContactId IN :contactToAccount.keySet() 
                AND ManagerId != null 
                AND IsActive = true
            ];

            System.debug('Partner Users found: ' + users);

            Map<Id, Id> accountToManager = new Map<Id, Id>();

            for (User u : users) {
                Id accId = contactToAccount.get(u.ContactId);
                if (accId != null && u.ManagerId != null) {
                    accountToManager.put(accId, u.ManagerId);
                    if (u.Manager.Email != null) {
                        managerEmailMap.put(u.ManagerId, u.Manager.Email);
                    }
                }
            }
            System.debug('managerEmailMap ==>'+managerEmailMap);

            for (ActionPlan ap : scope) {
                Vehicle v = vehicleMap.get(ap.TargetId);
                if (v == null) continue;

                Id managerId = accountToManager.get(v.CurrentOwnerId);
                if (managerId == null) continue;

                if (!managerToRows.containsKey(managerId)) {
                    managerToRows.put(managerId, new List<String>());
                }

                String row = '"' + 
                             (v.VehicleIdentificationNumber != null ? v.VehicleIdentificationNumber : '') + '","' +
                             (ap.Field_Fix__r != null ? ap.Field_Fix__r.Name : '') + '","' +
                             String.valueOf(ap.To_be_Completed_in_JC__c) + '"';

                managerToRows.get(managerId).add(row);
            }

            System.debug('Managers grouped so far: ' + managerToRows);
        } catch (Exception e) {
            System.debug('Error in execute method: ' + e.getMessage());
            throw new AuraHandledException('Error in execute method: ' + e.getMessage());
        }
    }

    global void finish(Database.BatchableContext bc) {
        try {
            System.debug('Finish called');
            System.debug('Total Managers: ' + managerToRows);

            if (managerToRows.isEmpty()) return;

            List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();

            OrgWideEmailAddress owea = [SELECT Id, Address, DisplayName 
                            FROM OrgWideEmailAddress 
                            WHERE Address = 'support@rideriver.com' 
                            LIMIT 1];

            for (Id managerId : managerToRows.keySet()) {
                String csvContent = 'VIN,Field Fix,Performed\n';
                csvContent += String.join(managerToRows.get(managerId), '\n');

                List<String> emailList = new List<String>();
                emailList.add(managerEmailMap.get(managerId));
                emailList.add('ramaryautil@gmail.com');

                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
                mail.setToAddresses(emailList);
                if (owea != null) {
                    mail.setOrgWideEmailAddressId(owea.Id);
                }
                mail.setSubject('Field Fix Not Performed - VIN Report');
                mail.setHtmlBody(buildHtmlBody(managerToRows.get(managerId).size()));
                mail.setSaveAsActivity(false);

                Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
                attachment.setBody(Blob.valueOf(csvContent));
                attachment.setFileName('FieldFixNotPerformed_' + Date.today().format() + '.csv');
                attachment.setContentType('text/csv');
                mail.setFileAttachments(new List<Messaging.EmailFileAttachment>{attachment});

                emails.add(mail);
            }

            System.debug('Emails to send: ' + emails.size());

            if (!emails.isEmpty()) {
                Messaging.sendEmail(emails);
            }
        } catch (Exception e) {
            System.debug('Error in finish method: ' + e.getMessage());
            throw new AuraHandledException('Error in finish method: ' + e.getMessage());
        }
    }

    global void execute(SchedulableContext sc) {
        try {
            System.debug('Scheduler triggered');
            Database.executeBatch(new ActionPlanNotPerformedScheduler(), 200);
        } catch (Exception e) {
            System.debug('Error in execute scheduler: ' + e.getMessage());
            throw new AuraHandledException('Error in execute scheduler: ' + e.getMessage());
        }
    }

    private static String buildHtmlBody(Integer orderCount) {
        String html = '<html><body>';
        html += '<p>Dear ASM,</p>';
        html += '<p>Please find the attached weekly CSV report containing all the VINs where the field fix has not been performed.</p>';
        html += '<p><b>Total Records:</b> <span style="font-size:16px;font-weight:bold;">' + orderCount + '</span></p>';
        html += '<br/><p>Regards,<br/>Ride River</p>';
        html += '</body></html>';
        return html;
    }


}