/**@author Ram Kumar
* @email ram.k@utilitarianlabs.com
* @create date 4-11-2025
* @modify date 4-11-2025
* @desc [Invocie Record Creation For Job Card]
**/

public class JobCardOrderInvoiceHandler {

    public static void CreateOrderInvoice(List<WorkOrder> newRecords, Map<Id, WorkOrder> oldMapRecords) {

        try {
            System.debug('CreateOrderInvoice started. Processing ' + newRecords.size() + ' new WorkOrders.');

            List<Job_Card_Invoice__c> invoicesToInsert = new List<Job_Card_Invoice__c>();
            Map<Id, Account> accountsToUpdate = new Map<Id, Account>();

            // Separate sequence trackers
            Map<Id, Integer> serviceSequenceTracker = new Map<Id, Integer>();
            Map<Id, Integer> insuranceSequenceTracker = new Map<Id, Integer>();

            List<WorkOrder> workOrdersToUpdate = new List<WorkOrder>();
            Set<Id> accountIds = new Set<Id>();

            // -----------------------------------
            // Identify eligible WorkOrders
            // -----------------------------------
            for (WorkOrder wrd : newRecords) {
                if (wrd.Status == 'Ready For Delivery'
                    && oldMapRecords.get(wrd.Id).Status != 'Ready For Delivery'
                    && wrd.Is_Order_Invoice_Generated__c == false
                    && wrd.Service_Center__c != null) {

                    accountIds.add(wrd.Service_Center__c);
                }
            }

            if (accountIds.isEmpty()) {
                System.debug('No Order Invoice was Created. Conditions not met.');
                return;
            }

            // -----------------------------------
            // Fetch Accounts (Service Centers)
            // -----------------------------------
            Map<Id, Account> accountMap = new Map<Id, Account>([
                SELECT Id,
                       Center_Code__c,
                       Invoice_Sequence_Service_Customer__c,
                       Invoice_Sequence_Service_Insurance__c
                FROM Account
                WHERE Id IN :accountIds
            ]);

            // -----------------------------------
            // Create Invoices
            // -----------------------------------
            for (WorkOrder wrd : newRecords) {

                if (wrd.Status == 'Ready For Delivery'
                    && oldMapRecords.get(wrd.Id).Status != 'Ready For Delivery'
                    && wrd.Is_Order_Invoice_Generated__c == false
                    && wrd.Service_Center__c != null
                    && accountMap.containsKey(wrd.Service_Center__c)) {

                    Account acc = accountMap.get(wrd.Service_Center__c);
                    String centre = acc.Center_Code__c;
                    String product = '';

                    // ========= SERVICE INVOICE =========
                    String serviceCompany = 'RC';

                    Integer serviceSeq = serviceSequenceTracker.containsKey(acc.Id)
                        ? serviceSequenceTracker.get(acc.Id)
                        : (acc.Invoice_Sequence_Service_Customer__c != null
                            ? Integer.valueOf(acc.Invoice_Sequence_Service_Customer__c)
                            : 1);

                    String serviceInvoiceId = GenerateInvoiceId.generateInvoiceId(
                        serviceCompany,
                        centre,
                        product,
                        String.valueOf(serviceSeq)
                    );

                    Job_Card_Invoice__c serviceInvoice = new Job_Card_Invoice__c();
                    serviceInvoice.Name = 'Service Invoice';
                    serviceInvoice.Invoice_Number__c = serviceInvoiceId;
                    serviceInvoice.Invoice_Type__c = 'Service';
                    serviceInvoice.Invoice_Date__c = System.Today();
                    serviceInvoice.Job_Card__c = wrd.Id;
                    invoicesToInsert.add(serviceInvoice);

                    serviceSeq++;
                    serviceSequenceTracker.put(acc.Id, serviceSeq);

                    // ========= INSURANCE INVOICE =========
                    if (wrd.RR_Job_Type__c == 'Accidental') {

                        String insuranceCompany = 'RI';

                        Integer insuranceSeq = insuranceSequenceTracker.containsKey(acc.Id)
                            ? insuranceSequenceTracker.get(acc.Id)
                            : (acc.Invoice_Sequence_Service_Insurance__c != null
                                ? Integer.valueOf(acc.Invoice_Sequence_Service_Insurance__c)
                                : 1);

                        String insuranceInvoiceId = GenerateInvoiceId.generateInvoiceId(
                            insuranceCompany,
                            centre,
                            product,
                            String.valueOf(insuranceSeq)
                        );

                        Job_Card_Invoice__c insuranceInvoice = new Job_Card_Invoice__c();
                        insuranceInvoice.Name = 'Insurance Invoice';
                        insuranceInvoice.Invoice_Number__c = insuranceInvoiceId;
                        insuranceInvoice.Invoice_Type__c = 'Insurance';
                        insuranceInvoice.Invoice_Date__c = System.Today();
                        insuranceInvoice.Job_Card__c = wrd.Id;
                        invoicesToInsert.add(insuranceInvoice);

                        insuranceSeq++;
                        insuranceSequenceTracker.put(acc.Id, insuranceSeq);
                    }

                    workOrdersToUpdate.add(wrd);
                }
            }

            // -----------------------------------
            // DML Operations
            // -----------------------------------
            if (!invoicesToInsert.isEmpty()) {

                insert invoicesToInsert;

                // Mark WorkOrders as invoiced
                for (WorkOrder wrd : workOrdersToUpdate) {
                    wrd.Is_Order_Invoice_Generated__c = true;
                }

                // Update Account sequences
                for (Id accId : serviceSequenceTracker.keySet()) {
                    Account accToUpdate = accountsToUpdate.containsKey(accId)
                        ? accountsToUpdate.get(accId)
                        : new Account(Id = accId);

                    accToUpdate.Invoice_Sequence_Service_Customer__c =
                        serviceSequenceTracker.get(accId);

                    accountsToUpdate.put(accId, accToUpdate);
                }

                for (Id accId : insuranceSequenceTracker.keySet()) {
                    Account accToUpdate = accountsToUpdate.containsKey(accId)
                        ? accountsToUpdate.get(accId)
                        : new Account(Id = accId);

                    accToUpdate.Invoice_Sequence_Service_Insurance__c =
                        insuranceSequenceTracker.get(accId);

                    accountsToUpdate.put(accId, accToUpdate);
                }

                if (!accountsToUpdate.isEmpty()) {
                    update accountsToUpdate.values();
                }

                if (!workOrdersToUpdate.isEmpty()) {
                    update workOrdersToUpdate;
                }

                System.debug('Invoices created: ' + invoicesToInsert.size());
            }

        } catch (Exception e) {
            System.debug('Error ==> ' + e.getMessage() + ' Line ==> ' + e.getLineNumber());
        }
    }
}