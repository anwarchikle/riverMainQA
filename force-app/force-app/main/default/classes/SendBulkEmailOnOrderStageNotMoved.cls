global class SendBulkEmailOnOrderStageNotMoved
implements Database.Batchable<SObject>, Schedulable {
    
    global Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([SELECT Id, OrderNumber, Status, Invoice_Date__c,Account.Name, Account.Phone,Dealer__r.Name,Dealer__r.Store_Name__c,
                                         CreatedBy.ManagerId,CreatedBy.Manager.Email FROM Order WHERE Status = 'RTO Registration' AND 
                                         Delivery_Date__c != NULL AND Delivery_Date__c <= LAST_N_DAYS:7]);
    }
    
    global void execute(Database.BatchableContext bc, List<Order> scope) {
        
        if (scope.isEmpty()) return;
        
        Map<Id, List<Order>> asmToOrders = new Map<Id, List<Order>>();
        Map<Id, String> asmToEmail = new Map<Id, String>();
        
        for (Order ord : scope) {
            if (ord.CreatedBy.ManagerId != null &&
                ord.CreatedBy.Manager.Email != null) {
                    
                    Id asmId = ord.CreatedBy.ManagerId;
                    
                    if (!asmToOrders.containsKey(asmId)) {
                        asmToOrders.put(asmId, new List<Order>());
                        asmToEmail.put(asmId, ord.CreatedBy.Manager.Email);
                    }
                    
                    asmToOrders.get(asmId).add(ord);
                }
        }
        
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        OrgWideEmailAddress owea = new OrgWideEmailAddress();
        owea = [SELECT Id, Address, DisplayName FROM OrgWideEmailAddress WHERE DisplayName='River Mobility'];
        
        for (Id asmId : asmToOrders.keySet()) {
            ContentVersion excelFile = createExcelFile(asmToOrders.get(asmId));
            
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new List<String>{asmToEmail.get(asmId),'mac.anwarchikle@gmail.com','salma@rideriver.com','sachethana@rideriver.com','harishng@rideriver.com','prathap@rideriver.com'});
            mail.setSubject('Vehicle Orders Aged ≥ 7 Days | Stage Not Moved - Excel Report');
            mail.setHtmlBody(buildHtmlBody(asmToOrders.get(asmId).size()));
            mail.setSaveAsActivity(false);
            
            if (excelFile != null) {
                Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
                attachment.setBody(excelFile.VersionData);
                attachment.setFileName(excelFile.Title);
                attachment.setContentType('application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
                mail.setFileAttachments(new List<Messaging.EmailFileAttachment>{attachment});
            }
            
            if (owea != null) {
                mail.setOrgWideEmailAddressId(owea.Id);
            }
            emails.add(mail);
        }
        
        System.debug('ASM count ====> ' + asmToOrders.size());
        System.debug('Emails prepared ====> ' + emails.size());
        
        if (!emails.isEmpty()) {
            System.debug('Emails prepared ====> ' + emails);
            Messaging.sendEmail(emails);
        }
    }
    
    global void finish(Database.BatchableContext bc) {
        AsyncApexJob job = [SELECT Status, NumberOfErrors FROM AsyncApexJob WHERE Id = :bc.getJobId()];
        System.debug('Batch Finished => ' + job.Status);
    }
    
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new SendBulkEmailOnOrderStageNotMoved(),200);
    }
    
    private static String buildHtmlBody(Integer orderCount) {
        String html = '<html><body>';
        html += '<h2>Vehicle Orders Aged ≥ 7 Days</h2>';
        html += '<p><b>Total Orders:</b> <span style="font-size:16px;font-weight:bold;">' + orderCount + '</span></p>';
        html += '<p>Please find the attached Excel report with detailed order information.</p>';
        html += '<br/><p>Regards,<br/>River Mobility Pvt. Ltd.</p>';
        html += '</body></html>';
        return html;
    }
    
    private static ContentVersion createExcelFile(List<Order> orders) {
        try {
            // Create CSV content (Excel can open CSV files)
            String csvContent = buildCSVContent(orders);
            
            // Create ContentVersion record
            ContentVersion cv = new ContentVersion();
            cv.Title = 'Vehicle Orders Report - ' + Date.today().format() + '.csv';
            cv.PathOnClient = 'Vehicle Orders Report - ' + Date.today().format() + '.csv';
            cv.VersionData = EncodingUtil.base64Decode(EncodingUtil.base64Encode(Blob.valueOf(csvContent)));
            cv.Description = 'Vehicle Orders Aged ≥ 7 Days - Stage Not Moved';
            
            insert cv;
            cv = [SELECT Id, Title, VersionData FROM ContentVersion WHERE Id = :cv.Id];
            
            return cv;
            
        } catch (Exception e) {
            System.debug('Error creating Excel file: ' + e.getMessage());
            return null;
        }
    }
    
    private static String buildCSVContent(List<Order> orders) {
        String csv = '';
        csv += 'Sr No,Order Number,Customer,Phone,Status,Invoice Date,Dealer,Store Name\n';
        
        Integer srNo = 1;
        for (Order ord : orders) {
            csv += srNo++ + ',';
            csv += '"' + (ord.OrderNumber != null ? ord.OrderNumber.replace('"', '""') : '') + '",';
            csv += '"' + (ord.Account != null && ord.Account.Name != null ? ord.Account.Name.replace('"', '""') : '') + '",';
            csv += '"' + (ord.Account != null && ord.Account.Phone != null ? ord.Account.Phone.replace('"', '""') : '') + '",';
            csv += '"' + (ord.Status != null ? ord.Status.replace('"', '""') : '') + '",';
            csv += '"' + (ord.Invoice_Date__c != null ? String.valueOf(ord.Invoice_Date__c) : '') + '",';
            csv += '"' + (ord.Dealer__r != null && ord.Dealer__r.Name != null ? ord.Dealer__r.Name.replace('"', '""') : '') + '",';
            csv += '"' + (ord.Dealer__r != null && ord.Dealer__r.Store_Name__c != null ? ord.Dealer__r.Store_Name__c.replace('"', '""') : '') + '"\n';
        }
        
        return csv;
    }
}