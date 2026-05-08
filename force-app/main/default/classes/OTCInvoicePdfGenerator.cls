/**
 * @description       : 
 * @author            : Ram Kumar
 * @group             : 
 * @last modified on  : 07-16-2025
 * @last modified by  : Ram Kumar
**/
public class OTCInvoicePdfGenerator {
    public static final Id otcRecordTypeId = Schema.SObjectType.Order.getRecordTypeInfosByName().get('OTC').getRecordTypeId();
    
    public static void handleOrderUpdate(List<Order> newList, Map<Id, Order> oldMap) {
        Datetime startTime = Datetime.now();
        
        Set<Id> recordTypeIds = new Set<Id>();
        Map<Id, Order> eligibleOrders = new Map<Id, Order>();
        Set<Id> dealerIds = new Set<Id>();
        
        for (Order ord : newList) {
            if (ord.Status == 'Invoice Generation' && oldMap.containsKey(ord.Id) && oldMap.get(ord.Id).Status != ord.Status) {
                recordTypeIds.add(ord.RecordTypeId);
                eligibleOrders.put(ord.Id, ord);
                if (ord.Dealer__c != null) {
                    dealerIds.add(ord.Dealer__c);
                }
            }
        }
        
        if (recordTypeIds.isEmpty() || eligibleOrders.isEmpty()) {
            return;
        }
        
        Map<Id, RecordType> rtMap = new Map<Id, RecordType>([
            SELECT Id, Name FROM RecordType WHERE Id IN :recordTypeIds
        ]);
        
        List<Id> finalEligibleOrderIds = new List<Id>();
        for (Order ord : eligibleOrders.values()) {
            RecordType rt = rtMap.get(ord.RecordTypeId);
            if (rt != null && rt.Name == 'OTC') {
                finalEligibleOrderIds.add(ord.Id);
            }
        }
        
        if (finalEligibleOrderIds.isEmpty()) {
            return;
        }
        
        List<AggregateResult> invoiceAggList = [
            SELECT Order__c, COUNT(Id)
            FROM Order_Invoice__c
            WHERE Order__c IN :finalEligibleOrderIds
            GROUP BY Order__c
        ];
        
        Set<Id> ordersWithInvoice = new Set<Id>();
        for (AggregateResult ar : invoiceAggList) {
            ordersWithInvoice.add((Id) ar.get('Order__c'));
        }
        
        List<Id> missingInvoiceOrderIds = new List<Id>();
        for (Id orderId : finalEligibleOrderIds) {
            if (!ordersWithInvoice.contains(orderId)) {
                missingInvoiceOrderIds.add(orderId);
            }
        }
        Boolean isSuccess = true;
        
        if (!missingInvoiceOrderIds.isEmpty()) {
            isSuccess = createInvoicesForOrders(missingInvoiceOrderIds);
        }
        
        if (isSuccess) {
            generateInvoicePdfAsync(finalEligibleOrderIds, dealerIds);
        }
    }
    
    @future(callout=true)
    private static void generateInvoicePdfAsync(List<Id> orderIds, Set<Id> dealerIds) {
        
        List<Attachment> attachmentsToInsert = new List<Attachment>();
        
        List<Order> orders = [
            SELECT Id, Dealer__c, OrderNumber FROM Order WHERE Id IN :orderIds
        ];
        
        Map<Id, Account> accMap = new Map<Id, Account>([
            SELECT Id, Center_Code__c FROM Account WHERE Id IN :dealerIds
        ]);
        
        Map<Id, Set<String>> orderIdToProductTypes = getProductTypesForOrders(orderIds);
        
        Map<Id, Map<String, Order_Invoice__c>> orderToInvoiceMap = new Map<Id, Map<String, Order_Invoice__c>>();
        
        for (Order_Invoice__c inv : [
            SELECT Id, Order__c, Invoice_Number__c, Invoice_Type__c
            FROM Order_Invoice__c
            WHERE Order__c IN :orderIds
        ]) {
            if (!orderToInvoiceMap.containsKey(inv.Order__c)) {
                orderToInvoiceMap.put(inv.Order__c, new Map<String, Order_Invoice__c>());
            }
            orderToInvoiceMap.get(inv.Order__c).put(inv.Invoice_Type__c, inv);
        }
        
        for (Order ord : orders) {
            try {
                if (ord.Dealer__c == null || !accMap.containsKey(ord.Dealer__c)) {
                    continue;
                }
                
                Set<String> productTypes = orderIdToProductTypes.get(ord.Id);
                if (productTypes == null || productTypes.isEmpty()) {
                    continue;
                }
                
                Boolean hasPartsOrAccessories = productTypes.contains('Parts') || productTypes.contains('Accessories');
                
                if (hasPartsOrAccessories) {
                    try {
                        String invoiceType = 'Accessories Invoice';
                        String productLabel = 'Accessories';
                        
                        Order_Invoice__c inv = orderToInvoiceMap.containsKey(ord.Id)
                            ? orderToInvoiceMap.get(ord.Id).get(invoiceType)
                            : null;
                        
                        String invoiceSequenceVH = (inv != null) ? inv.Invoice_Number__c : 'RV_INVOICE_VH';
                        
                        PageReference pdfPage = Page.NewAccessoriesInvoicePDF;
                        pdfPage.getParameters().put('id', ord.Id);
                        pdfPage.getParameters().put('sequence', invoiceSequenceVH);
                        
                        Blob pdfBlob = Test.isRunningTest() ? Blob.valueOf('Test') : pdfPage.getContentAsPDF();
                        
                        String attachmentName = 'OTC ' + productLabel + ' Invoice ' +
                            ord.OrderNumber + '-' + Date.today().format() + ' ' +
                            System.now().format('h:mm a') + '.pdf';
                        
                        attachmentsToInsert.add(new Attachment(
                            ParentId = ord.Id,
                            Name = attachmentName,
                            Body = pdfBlob,
                            ContentType = 'application/pdf'
                        ));
                    } catch (Exception eInner) {
                        System.debug('Error message ==>'+eInner.getMessage() + ' '+'Line Number==>'+ eInner.getLineNumber());
                    }
                }
                
                if (productTypes.contains('Merchandise')) {
                    try {
                        String invoiceType = 'Merchandise Invoice';
                        
                        Order_Invoice__c inv = orderToInvoiceMap.containsKey(ord.Id)
                            ? orderToInvoiceMap.get(ord.Id).get(invoiceType)
                            : null;
                        
                        String invoiceSequenceVH = (inv != null) ? inv.Invoice_Number__c : 'RV_INVOICE_VH';
                        
                        PageReference pdfPage = Page.NewMerchandiseInvoicePDF;
                        pdfPage.getParameters().put('id', ord.Id);
                        pdfPage.getParameters().put('sequence', invoiceSequenceVH);
                        
                        Blob pdfBlob = Test.isRunningTest() ? Blob.valueOf('Test') : pdfPage.getContentAsPDF();
                        
                        String attachmentName = 'OTC Merchandise Invoice ' +
                            ord.OrderNumber + '-' + Date.today().format() + ' ' +
                            System.now().format('h:mm a') + '.pdf';
                        
                        attachmentsToInsert.add(new Attachment(
                            ParentId = ord.Id,
                            Name = attachmentName,
                            Body = pdfBlob,
                            ContentType = 'application/pdf'
                        ));
                    } catch (Exception eInner) {
                        System.debug('Error message ==>'+eInner.getMessage() + ' '+'Line Number==>'+ eInner.getLineNumber());
                    }
                }
                
            } catch (Exception e) {
                System.debug('Error message ==>'+e.getMessage() + ' '+'Line Number==>'+ e.getLineNumber());
            }
        }
        
        if (!attachmentsToInsert.isEmpty()) {
            insert attachmentsToInsert;
        }
    }
    
    private static Map<Id, Set<String>> getProductTypesForOrders(List<Id> orderIds) {
        Map<Id, Set<String>> orderIdToProductTypes = new Map<Id, Set<String>>();
        
        for (OrderItem oi : [
            SELECT OrderId, Type__c FROM OrderItem
            WHERE OrderId IN :orderIds AND Type__c != null
        ]) {
            if (!orderIdToProductTypes.containsKey(oi.OrderId)) {
                orderIdToProductTypes.put(oi.OrderId, new Set<String>());
            }
            orderIdToProductTypes.get(oi.OrderId).add(oi.Type__c);
        }
        
        return orderIdToProductTypes;
    }
    
    private static Boolean createInvoicesForOrders(List<Id> orderIds) {
        try {
            List<Order> orders = [
                SELECT Id, Dealer__c
                FROM Order
                WHERE Id IN :orderIds
            ];
            
            Set<Id> dealerIds = new Set<Id>();
            for (Order o : orders) {
                if (o.Dealer__c != null) {
                    dealerIds.add(o.Dealer__c);
                }
            }
            
            Map<Id, Account> accMap = new Map<Id, Account>(
                [SELECT Id, Invoice_Sequence__c, Center_Code__c FROM Account WHERE Id IN :dealerIds]
            );
            
            Map<Id, Set<String>> orderIdToTypes = new Map<Id, Set<String>>();
            
            for (OrderItem oi : [
                SELECT OrderId, Type__c
                FROM OrderItem
                WHERE OrderId IN :orderIds AND Type__c != null
            ]) {
                if (!orderIdToTypes.containsKey(oi.OrderId)) {
                    orderIdToTypes.put(oi.OrderId, new Set<String>());
                }
                orderIdToTypes.get(oi.OrderId).add(oi.Type__c);
            }
            
            List<Order_Invoice__c> invoicesToInsert = new List<Order_Invoice__c>();
            Map<Id, Integer> accToSeqUpdate = new Map<Id, Integer>();
            
            for (Order ord : orders) {
                
                if (!orderIdToTypes.containsKey(ord.Id)) continue;
                
                Set<String> types = orderIdToTypes.get(ord.Id);
                Account acc = accMap.get(ord.Dealer__c);
                
                if (acc == null) continue;
                
                Integer seq = acc.Invoice_Sequence__c != null
                    ? Integer.valueOf(acc.Invoice_Sequence__c)
                    : 0;
                
                if (types.contains('Accessories') || types.contains('Parts')) {
                    
                    String seqStr = GenerateInvoiceId.generateInvoiceId(
                        'RV',
                        acc.Center_Code__c,
                        'AC',
                        String.valueOf(seq + 1)
                    );
                    
                    invoicesToInsert.add(new Order_Invoice__c(
                        Name = 'Accessories Invoice',
                        Invoice_Number__c = seqStr,
                        Invoice_Type__c = 'Accessories Invoice',
                        Order__c = ord.Id
                    ));
                    
                    seq++;
                }
                
                if (types.contains('Merchandise')) {
                    
                    String seqStr = GenerateInvoiceId.generateInvoiceId(
                        'RV',
                        acc.Center_Code__c,
                        'MD',
                        String.valueOf(seq + 1)
                    );
                    
                    invoicesToInsert.add(new Order_Invoice__c(
                        Name = 'Merchandise Invoice',
                        Invoice_Number__c = seqStr,
                        Invoice_Type__c = 'Merchandise Invoice',
                        Order__c = ord.Id
                    ));
                    
                    seq++;
                }
                
                if (!accToSeqUpdate.containsKey(acc.Id) || accToSeqUpdate.get(acc.Id) < seq) {
                    accToSeqUpdate.put(acc.Id, seq);
                }
            }
            
            if (!invoicesToInsert.isEmpty()) {
                insert invoicesToInsert;
            }
            
            List<Account> accUpdates = new List<Account>();
            for (Id accId : accToSeqUpdate.keySet()) {
                accUpdates.add(new Account(
                    Id = accId,
                    Invoice_Sequence__c = accToSeqUpdate.get(accId)
                ));
            }
            
            if (!accUpdates.isEmpty()) {
                update accUpdates;
            }
            
            return true; 
            
        } catch (Exception e) {
            System.debug('Invoice creation failed: ' + e.getMessage());
            return false;
        }
    }
}