global class SixAmAccountAndVehicleReport implements Schedulable{
    global void execute(SchedulableContext sc) {
         
   
        Id reportId = System.Label.Account_Vehicle_Report_Id;
         
        System.debug('reportId===>'+reportId);

       
         List<String> toEmails = new List<String>();
         for (String e : System.Label.Vehicle_Account_Report_Recipients.split(',')) {
             toEmails.add(e.trim());
         }
         
         System.debug('toEmails==>'+toEmails);

        
        Reports.ReportResults results =
            Reports.ReportManager.runReport(reportId, true);
         
         if (results.getFactMap() == null ||
             !results.getFactMap().containsKey('T!T')) {
                 System.debug('No report data found.');
                 return;
             }
 

        Reports.ReportMetadata meta = results.getReportMetadata();
        Reports.ReportExtendedMetadata extMeta = results.getReportExtendedMetadata();
        Reports.ReportFactWithDetails fact =
            (Reports.ReportFactWithDetails) results.getFactMap().get('T!T');
         
        
     
        String csv = '';

       
        List<String> headers = new List<String>();
        for (String colKey : meta.getDetailColumns()) {
            headers.add(extMeta.getDetailColumnInfo().get(colKey).getLabel());
        }
        csv += String.join(headers, ',') + '\n';

        
        for (Reports.ReportDetailRow row : fact.getRows()) {
            List<String> rowData = new List<String>();
            for (Reports.ReportDataCell cell : row.getDataCells()) {
                String value = cell.getLabel();
                if (value != null && value.contains(',')) {
                    value = '"' + value + '"';
                }
                rowData.add(value);
            }
            csv += String.join(rowData, ',') + '\n';
        }
         
        OrgWideEmailAddress[] orgWideEmail = [
            SELECT Id FROM OrgWideEmailAddress WHERE Address = 'support@rideriver.com' LIMIT 1
        ]; 
        
        Messaging.EmailFileAttachment attachment =
            new Messaging.EmailFileAttachment();
        attachment.setFileName('Report_' + Date.today() + '.csv');
        attachment.setBody(Blob.valueOf(csv));
        attachment.setContentType('text/csv');

      
        Messaging.SingleEmailMessage email =
            new Messaging.SingleEmailMessage();
        email.setToAddresses(toEmails);
        email.setSubject('New Account and Vehicle report Report');
        email.setPlainTextBody('Please find the attached CSV report.');
        email.setFileAttachments(
            new List<Messaging.EmailFileAttachment>{ attachment }
        );
         if (!orgWideEmail.isEmpty()) {
             email.setOrgWideEmailAddressId(orgWideEmail[0].Id);
         } 

         try {
             Messaging.sendEmail(
                 new List<Messaging.SingleEmailMessage>{ email }
             );
         } catch (Exception e) {
             System.debug('Email failed: ' + e.getMessage());
         }
    }


}