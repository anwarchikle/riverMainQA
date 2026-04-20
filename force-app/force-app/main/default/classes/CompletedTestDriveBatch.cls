global class CompletedTestDriveBatch
implements Database.Batchable<SObject>, Database.Stateful {
    
    // Store-wise aggregation
    Map<String, Integer> storeToCount = new Map<String, Integer>();
    Map<String, List<Lead>> storeToLeads = new Map<String, List<Lead>>();
    
    // ---------------- START ----------------
    global Database.QueryLocator start(Database.BatchableContext bc) {
        
        Date y = Date.today().addDays(-1);
        
        DateTime startDt = DateTime.newInstance(y, Time.newInstance(0, 0, 0, 0));
        DateTime endDt   = DateTime.newInstance(y, Time.newInstance(23, 59, 59, 999));
        
        return Database.getQueryLocator([
            SELECT Id,
            Lead__r.Id,
            Lead__r.Name,
            Lead__r.Status,
            Lead__r.LeadSource,
            Lead__r.Stores_Name__c,Test_Drive_Completed_Date__c
            FROM Test_Drive__c
            WHERE Test_Drive_Completed_Date__c =: y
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
        
        String htmlBody = buildHtmlBody();
        String csvBody  = buildCsvBody();
        
        List<String> toEmails = System.Label.TestDriveReportRecipients.split(',');
                    
                    if (toEmails.isEmpty()) return;
        
        OrgWideEmailAddress[] owea = [
            SELECT Id FROM OrgWideEmailAddress
            WHERE Address = 'support@rideriver.com'
            LIMIT 1
        ];
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(toEmails);
        mail.setSubject('Completed Test Drives Report – ' + Date.today().addDays(-1).format());
        mail.setHtmlBody(htmlBody);
        mail.setOrgWideEmailAddressId(owea[0].Id);
        
        Messaging.EmailFileAttachment csvAttachment = new Messaging.EmailFileAttachment();
        csvAttachment.setFileName(
            'Completed_Test_Drives_' + Date.today().addDays(-1).format() + '.csv'
        );
        csvAttachment.setBody(Blob.valueOf(csvBody));
        csvAttachment.setContentType('text/csv');
        
        mail.setFileAttachments(new Messaging.EmailFileAttachment[] { csvAttachment });
        
        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
    }
    
    // ---------------- HTML BODY ----------------
    private String buildHtmlBody() {
        
        String html =
            '<html><body>' +
            '<h2>Completed Test Drives – Yesterday</h2>' +
            '<table border="1" cellpadding="6" cellspacing="0" style="border-collapse:collapse;">' +
            '<tr style="background-color:#f2f2f2;">' +
            '<th>Store Name</th>' +
            '<th>Completed Count</th>' +
            '<th>Lead Name</th>' +
            '<th>Lead Status</th>' +
            '<th>Lead Source</th>' +
            '</tr>';
        
        for (String store : storeToLeads.keySet()) {
            
            List<Lead> leads = storeToLeads.get(store);
            Integer count = storeToCount.get(store);
            Integer rowSpan = leads.size();
            
            for (Integer i = 0; i < leads.size(); i++) {
                
                Lead l = leads[i];
                html += '<tr>';
                
                // ✅ ONE cell, vertically centered
                if (i == 0) {
                    html +=
                        '<td rowspan="' + rowSpan + '" style="vertical-align:middle;text-align:center;font-weight:bold;">'
                        + store +
                        '</td>' +
                        '<td rowspan="' + rowSpan + '" style="vertical-align:middle;text-align:center;font-weight:bold;">'
                        + count +
                        '</td>';
                }
                
                html +=
                    '<td>' + l.Name + '</td>' +
                    '<td>' + l.Status + '</td>' +
                    '<td>' + l.LeadSource + '</td>' +
                    '</tr>';
            }
        }
        
        html += '</table></body></html>';
        return html;
    }
    
    
    // ---------------- CSV BODY ----------------
    private String buildCsvBody() {
        
        String csv =
            'Store Name,Completed Count,Lead Name,Lead Status,Lead Source\n';
        
        for (String store : storeToLeads.keySet()) {
            
            List<Lead> leads = storeToLeads.get(store);
            Integer count = storeToCount.get(store);
            
            Integer middleIndex = leads.size() / 2;
            
            for (Integer i = 0; i < leads.size(); i++) {
                
                Lead l = leads[i];
                
                // ✅ Put Store + Count ONLY on middle row
                if (i == middleIndex) {
                    csv +=
                        '"' + store + '",' +
                        count + ',' +
                        '"' + l.Name + '",' +
                        '"' + l.Status + '",' +
                        '"' + l.LeadSource + '"\n';
                } else {
                    csv +=
                        ',,' +
                        '"' + l.Name + '",' +
                        '"' + l.Status + '",' +
                        '"' + l.LeadSource + '"\n';
                }
            }
        }
        
        return csv;
    }
    
}