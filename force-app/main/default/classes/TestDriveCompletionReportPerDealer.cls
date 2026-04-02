global class TestDriveCompletionReportPerDealer 
implements Database.Batchable<SObject>, Database.Stateful {
    
    // Store-wise aggregation
    Map<String, List<Lead>> storeToLeads = new Map<String, List<Lead>>();
    Map<String, Integer> storeToCount   = new Map<String, Integer>();
    
    // ---------------- START ----------------
    global Database.QueryLocator start(Database.BatchableContext bc) {
        
        Date yesterday = Date.today().addDays(-1);
        
        return Database.getQueryLocator([
            SELECT Id,
            Lead__r.Id,
            Lead__r.Name,
            Lead__r.Status,
            Lead__r.LeadSource,
            Lead__r.Stores_Name__c,
            Test_Drive_Completed_Date__c
            FROM Test_Drive__c
            WHERE Test_Drive_Completed_Date__c =: yesterday
            AND Lead__r.Stores_Name__c != NULL
        ]);
    }
    
    // ---------------- EXECUTE ----------------
    global void execute(Database.BatchableContext bc, List<Test_Drive__c> scope) {
        
        for (Test_Drive__c td : scope) {
            
            String storeName = td.Lead__r.Stores_Name__c;
            
            if (!storeToLeads.containsKey(storeName)) {
                storeToLeads.put(storeName, new List<Lead>());
                storeToCount.put(storeName, 0);
            }
            
            storeToLeads.get(storeName).add(td.Lead__r);
            storeToCount.put(storeName, storeToCount.get(storeName) + 1);
        }
    }
    
    // ---------------- FINISH ----------------
    global void finish(Database.BatchableContext bc) {
        
        if (storeToLeads.isEmpty()) return;
        
        Set<String> storeNames = storeToLeads.keySet();
        
        Map<String, Account> storeToAccount = new Map<String, Account>();
        
        for (Account acc : [
            SELECT Id, Store_Name__c, Email__c
            FROM Account
            WHERE Store_Name__c IN :storeNames
            AND Email__c != NULL
        ]) {
            storeToAccount.put(acc.Store_Name__c, acc);
        }
        
        List<String> ccEmails = System.Label.TestDriveReportRecipients.split(',');
        
        OrgWideEmailAddress[] owea = [
            SELECT Id FROM OrgWideEmailAddress
            WHERE Address = 'support@rideriver.com'
            LIMIT 1
        ];
        
        // ✅ Collect all emails first
        List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();
        
        for (String store : storeToLeads.keySet()) {
            
            if (!storeToAccount.containsKey(store)) continue;
            
            Account acc = storeToAccount.get(store);
            if (String.isBlank(acc.Email__c)) continue;
            
            List<Lead> leads = storeToLeads.get(store);
            Integer count = storeToCount.get(store);
            
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            
            mail.setToAddresses(new List<String>{ acc.Email__c });
            mail.setCcAddresses(ccEmails);
            
            mail.setSubject(
                'Completed Test Drives Report – ' +
                Date.today().addDays(-1).format() +
                ' | Store: ' + store
            );
            
            mail.setHtmlBody(buildHtmlBody(store, leads, count));
            
            if (!owea.isEmpty()) {
                mail.setOrgWideEmailAddressId(owea[0].Id);
            }
            
            Messaging.EmailFileAttachment csvAttachment = new Messaging.EmailFileAttachment();
            csvAttachment.setFileName(
                'Completed_Test_Drives_' + store + '_' +
                Date.today().addDays(-1).format() + '.csv'
            );
            csvAttachment.setBody(Blob.valueOf(buildCsvBody(store, leads, count)));
            csvAttachment.setContentType('text/csv');
            
            mail.setFileAttachments(
                new Messaging.EmailFileAttachment[] { csvAttachment }
            );
            
            emailList.add(mail);
        }
        
        
        if (!emailList.isEmpty()) {
            Messaging.sendEmail(emailList);
        }
    }
    
    
    // ---------------- HTML BODY ----------------
    private String buildHtmlBody(String store, List<Lead> leads, Integer count) {
        
        String html =
            '<html><body>' +
            '<h2>Completed Test Drives – Yesterday</h2>' +
            '<h3>Store: ' + store + '</h3>' +
            '<p><b>Total Completed:</b> ' + count + '</p>' +
            '<table border="1" cellpadding="6" cellspacing="0" style="border-collapse:collapse;">' +
            '<tr style="background-color:#f2f2f2;">' +
            '<th>Lead Name</th>' +
            '<th>Lead Status</th>' +
            '<th>Lead Source</th>' +
            '</tr>';
        
        for (Lead l : leads) {
            html +=
                '<tr>' +
                '<td>' + l.Name + '</td>' +
                '<td>' + l.Status + '</td>' +
                '<td>' + l.LeadSource + '</td>' +
                '</tr>';
        }
        
        html += '</table></body></html>';
        
        return html;
    }
    
    // ---------------- CSV BODY ----------------
    private String buildCsvBody(String store, List<Lead> leads, Integer count) {
        
        String csv = 
            'Store Name,' + store + '\n' +
            'Total Completed,' + count + '\n\n' +
            'Lead Name,Lead Status,Lead Source\n';
        
        for (Lead l : leads) {
            csv +=
                '"' + l.Name + '",' +
                '"' + l.Status + '",' +
                '"' + l.LeadSource + '"\n';
        }
        
        return csv;
    }
}