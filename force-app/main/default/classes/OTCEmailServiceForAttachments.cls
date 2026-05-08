/**
 * @description       : 
 * @author            : Aniket Karmakar
 * @group             : 
 * @last modified on  : 04-27-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public without sharing class OTCEmailServiceForAttachments {

    public class Request {
        @InvocableVariable(required=true)
        public Id recordId;
    }

    @InvocableMethod(label='Send OTC Email After Integration')
    public static void sendEmailFromFlow(List<Request> requests) {

        try {

            Set<Id> orderIds = new Set<Id>();

            for (Request req : requests) {
                if (req.recordId != null) {
                    orderIds.add(req.recordId);
                }
            }

            if (orderIds.isEmpty()) return;

            List<Order> orders = [
                SELECT Id, AccountId, EW_Success__c, RSA_Success__c,
                       Vehicle_Email__c, Reason_for_Vehicle_Email__c
                FROM Order
                WHERE Id IN :orderIds
            ];

            Set<Id> accountIds = new Set<Id>();
            for (Order ord : orders) {
                if (ord.AccountId != null) {
                    accountIds.add(ord.AccountId);
                }
            }

            if (accountIds.isEmpty()) return;

            EmailTemplate emailTemp = [
                SELECT Id, Subject, Body
                FROM EmailTemplate
                WHERE DeveloperName = 'OTC_Template'
                LIMIT 1
            ];

            List<Attachment> templateAttachments = [
                SELECT Id, Name, Body
                FROM Attachment
                WHERE ParentId = :emailTemp.Id
            ];

            Messaging.EmailFileAttachment ewAttachment;
            Messaging.EmailFileAttachment rsaAttachment;

            for (Attachment att : templateAttachments) {
                Messaging.EmailFileAttachment efa = new Messaging.EmailFileAttachment();
                efa.setFileName(att.Name);
                efa.setBody(att.Body);

                if (att.Name != null && att.Name.contains('Extended Warranty')) {
                    ewAttachment = efa;
                } else {
                    rsaAttachment = efa;
                }
            }

            Map<Id, Account> accMap = new Map<Id, Account>([
                SELECT Id, Name, Email__c
                FROM Account
                WHERE Id IN :accountIds
            ]);

            OrgWideEmailAddress owe = [
                SELECT Id
                FROM OrgWideEmailAddress
                WHERE Address = 'support@rideriver.com'
                LIMIT 1
            ];

            List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
            Map<Integer, Id> emailIndexToOrderId = new Map<Integer, Id>();
            Integer index = 0;

            for (Order ord : orders) {

                if (ord.Vehicle_Email__c == true) continue;

                Account acc = accMap.get(ord.AccountId);
                if (acc == null || String.isBlank(acc.Email__c)) continue;

                Boolean hasEW  = ord.EW_Success__c == 'Success';
                Boolean hasRSA = ord.RSA_Success__c == 'Success';

                if (!hasEW && !hasRSA) continue;

                Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();

                String body = emailTemp.Body.replace('{Customer Name}', acc.Name);

                mail.setToAddresses(new List<String>{acc.Email__c});
                mail.setSubject(emailTemp.Subject);
                mail.setPlainTextBody(body);
                mail.setOrgWideEmailAddressId(owe.Id);

                List<Messaging.EmailFileAttachment> finalAttachments = new List<Messaging.EmailFileAttachment>();

                if (hasEW && ewAttachment != null) {
                    finalAttachments.add(ewAttachment);
                }

                if (hasRSA && rsaAttachment != null) {
                    finalAttachments.add(rsaAttachment);
                }

                mail.setFileAttachments(finalAttachments);

                emails.add(mail);
                emailIndexToOrderId.put(index, ord.Id);
                index++;
            }

            if (!emails.isEmpty()) {

                Messaging.SendEmailResult[] results = Messaging.sendEmail(emails);
                List<Order> ordersToUpdate = new List<Order>();

                for (Integer i = 0; i < results.size(); i++) {

                    Order ordToUpdate = new Order(Id = emailIndexToOrderId.get(i));

                    if (results[i].isSuccess()) {
                        ordToUpdate.Vehicle_Email__c = true;
                        ordToUpdate.Reason_for_Vehicle_Email__c = null;
                    } else {
                        ordToUpdate.Vehicle_Email__c = false;

                        String errorMsg = '';
                        for (Messaging.SendEmailError err : results[i].getErrors()) {
                            errorMsg += err.getMessage() + ' ';
                        }

                        ordToUpdate.Reason_for_Vehicle_Email__c = errorMsg;
                    }

                    ordersToUpdate.add(ordToUpdate);
                }

                if (!ordersToUpdate.isEmpty()) {
                    update ordersToUpdate;
                }
            }

        } catch (Exception e) {
            System.debug('Error: ' + e.getMessage() + ' Line: ' + e.getLineNumber());
        }
    }
}