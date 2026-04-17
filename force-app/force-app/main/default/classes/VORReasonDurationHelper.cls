public class VORReasonDurationHelper {
    public static void VORReasonDurationUpdate(List<VOR__c> newVORList,Map<Id,VOR__c> MapVORList){
        try{
            DateTime now = System.now();
            for (VOR__c acc : newVORList) {
                VOR__c oldAcc = MapVORList.get(acc.Id);
                system.debug('oldAcc == >'+oldAcc);
                if (acc.VOR_Reason__c != oldAcc.VOR_Reason__c) {
                    if (oldAcc.Reason_Entered_Date__c != null) {
                        Long durationInMillis = now.getTime() - oldAcc.Reason_Entered_Date__c.getTime();
                        Decimal totalMinutes = durationInMillis / (1000 * 60);
                        //Decimal durationInHours = totalMinutes / 60;
                        //Decimal durationInDays = totalMinutes / 1440;
                        Decimal durationInDays = Math.floor(durationInMillis / (1000 * 60 * 60 * 24)); // rounds down
                        
                        if (oldAcc.VOR_Reason__c == 'Awaiting Daignosis') {
                            acc.Awaiting_Diagnosis_in_Days__c	 = (oldAcc.Awaiting_Diagnosis_in_Days__c	 != null ? oldAcc.Awaiting_Diagnosis_in_Days__c	 : 0) + durationInDays;
                        }
                        if (oldAcc.VOR_Reason__c == 'Awaiting Parts') {
                            acc.Awaiting_Parts_in_Days__c = (oldAcc.Awaiting_Parts_in_Days__c != null ? oldAcc.Awaiting_Parts_in_Days__c : 0) + durationInDays;
                        }
                        if (oldAcc.VOR_Reason__c == 'Insurance Stage 1') {
                            acc.Insurance_Stage_1_in_Days__c = (oldAcc.Insurance_Stage_1_in_Days__c != null ? oldAcc.Insurance_Stage_1_in_Days__c : 0) + durationInDays;
                        }
                        if (oldAcc.VOR_Reason__c == 'Insurance Stage 2') {
                            acc.Insurance_Stage_2_in_Days__c = (oldAcc.Insurance_Stage_2_in_Days__c != null ? oldAcc.Insurance_Stage_2_in_Days__c : 0) + durationInDays;
                        }
                        if (oldAcc.VOR_Reason__c == 'Awaiting Allotment') {
                            acc.Awaiting_Allotment_in_Days__c	 = (oldAcc.Awaiting_Allotment_in_Days__c	 != null ? oldAcc.Awaiting_Allotment_in_Days__c	 : 0) + durationInDays;
                        }
                        if (oldAcc.VOR_Reason__c == 'Customer Approval') {
                            acc.Customer_Approval_in_Days__c = (oldAcc.Customer_Approval_in_Days__c != null ? oldAcc.Customer_Approval_in_Days__c : 0) + durationInDays;
                        }
                        if (oldAcc.VOR_Reason__c == 'Ready for Delivery') {
                            acc.Ready_for_Delivery_in_Days__c = (oldAcc.Ready_for_Delivery_in_Days__c != null ? oldAcc.Ready_for_Delivery_in_Days__c : 0) + durationInDays;
                        }
                        if (oldAcc.VOR_Reason__c == 'Rework') {
                            acc.Rework_in_Days__c = (oldAcc.Rework_in_Days__c != null ? oldAcc.Rework_in_Days__c : 0) + durationInDays;
                        }
                    }
                    acc.Reason_Entered_Date__c = now;
                }
            }
        }catch(Exception e){
            System.debug('Error Message ==>'+e.getMessage()+' && Error Line == >'+e.getLineNumber());
        }
    }
    
    //Added ByRam 11-12-25
    
      
   public static void SendEmailBasedOnReasons(List<VOR__c> newRecords, Map<Id, VOR__c> oldMapRecords) {
        try {
            System.debug('Started SendEmailBasedOnReasons method. Number of new records: ' + newRecords.size());
            
           
            Group awaitingDiagnosisGroup = [SELECT Id FROM Group WHERE DeveloperName = 'VOR_Awaiting_Diagnosis_Grp' LIMIT 1];
            Group awaitingPartsGroup = [SELECT Id FROM Group WHERE DeveloperName = 'VOR_Awaiting_Parts_Grp' LIMIT 1];
            
            
            Set<Id> awaitingDiagnosisUserIds = new Set<Id>();
            Set<Id> awaitingPartsUserIds = new Set<Id>();
            
            for (GroupMember gm : [SELECT UserOrGroupId, GroupId FROM GroupMember WHERE GroupId IN :new Set<Id>{awaitingDiagnosisGroup.Id, awaitingPartsGroup.Id}]) {
                if (gm.GroupId == awaitingDiagnosisGroup.Id) {
                    awaitingDiagnosisUserIds.add(gm.UserOrGroupId);
                } else if (gm.GroupId == awaitingPartsGroup.Id) {
                    awaitingPartsUserIds.add(gm.UserOrGroupId);
                }
            }
            
            Map<Id, User> users = new Map<Id, User>([SELECT Id, Email FROM User WHERE Id IN :awaitingDiagnosisUserIds OR Id IN :awaitingPartsUserIds]);
            
            Set<String> awaitingDiagnosisEmails = new Set<String>();
            Set<String> awaitingPartsEmails = new Set<String>();
            
            
            for (Id userId : awaitingDiagnosisUserIds) {
                if (users.containsKey(userId)) {
                    awaitingDiagnosisEmails.add(users.get(userId).Email);
                }
            }
            for (Id userId : awaitingPartsUserIds) {
                if (users.containsKey(userId)) {
                    awaitingPartsEmails.add(users.get(userId).Email);
                }
            }
            
            
            Map<String, EmailTemplate> templateMap = new Map<String, EmailTemplate>();
            for (EmailTemplate et : [SELECT Id, Body, HtmlValue, DeveloperName FROM EmailTemplate WHERE DeveloperName IN ('VOR_Awaiting_Diagnosis', 'VOR_Awaiting_Parts')]) {
                templateMap.put(et.DeveloperName, et);
            }
            
            
            Set<Id> jobCardIds = new Set<Id>();
            Set<Id> serviceCenterIds = new Set<Id>();
           // Set<Id> purchaseOrderIds = new Set<Id>();
            Set<Id> vehicleIds = new Set<Id>();
            
            for (VOR__c newRecord : newRecords) {
                System.debug( 'job card==>'+NewRecord.Job_Card__c);
                if (newRecord.Job_Card__c != null) jobCardIds.add(newRecord.Job_Card__c);
                if (newRecord.Service_Center__c != null) serviceCenterIds.add(newRecord.Service_Center__c);
                //if (newRecord.Purchase_Order__c != null) purchaseOrderIds.add(newRecord.Purchase_Order__c);
                if (newRecord.Vehicle__c != null) vehicleIds.add(newRecord.Vehicle__c);
            }
            
            Map<Id, WorkOrder> jobCardMap = new Map<Id, WorkOrder>([SELECT Id, WorkOrderNumber FROM WorkOrder WHERE Id IN :jobCardIds]);
            Map<Id, Account> serviceCenterMap = new Map<Id, Account>([SELECT Id, Name FROM Account WHERE Id IN :serviceCenterIds]);
           // Map<Id, ProductRequest> purchaseOrderMap = new Map<Id, ProductRequest>([SELECT Id, ProductRequestNumber FROM ProductRequest WHERE Id IN :purchaseOrderIds]);
            Map<Id, Vehicle> vehicleMap = new Map<Id, Vehicle>([SELECT Id, Name, VehicleIdentificationNumber FROM Vehicle WHERE Id IN :vehicleIds]);
            
            
            List<Messaging.SingleEmailMessage> emailMessages = new List<Messaging.SingleEmailMessage>();
            
            for (VOR__c newRecord : newRecords) {
                VOR__c oldRecord = oldMapRecords.get(newRecord.Id);
                
                WorkOrder jobCard = jobCardMap.get(newRecord.Job_Card__c);
                Account serviceCenter = serviceCenterMap.get(newRecord.Service_Center__c);
                //ProductRequest purchaseOrder = purchaseOrderMap.get(newRecord.Purchase_Order__c);
                Vehicle vehicle = vehicleMap.get(newRecord.Vehicle__c);
                
                if (newRecord.VOR_Reason__c == 'Awaiting Diagnosis' && (oldRecord == null || oldRecord.VOR_Reason__c != 'Awaiting Diagnosis')) {
                    Messaging.SingleEmailMessage mail = createEmailMessage(awaitingDiagnosisEmails, templateMap.get('VOR_Awaiting_Diagnosis'), newRecord, jobCard, serviceCenter, vehicle);
                    emailMessages.add(mail);
                }
                
                if (newRecord.VOR_Reason__c == 'Awaiting Parts' && (oldRecord == null || oldRecord.VOR_Reason__c != 'Awaiting Parts')) {
                    Messaging.SingleEmailMessage mail = createEmailMessage(awaitingPartsEmails, templateMap.get('VOR_Awaiting_Parts'), newRecord, jobCard, serviceCenter, vehicle);
                    emailMessages.add(mail);
                }
            }
            
            if (!emailMessages.isEmpty()) {
                Messaging.sendEmail(emailMessages);
            }
            
            System.debug('Emails sent to: ' + emailMessages.size());
        } catch (Exception e) {
            System.debug('Exception at line ' + e.getLineNumber() + ' Error Message ==> ' + e.getMessage());
        }
    }
    
    private static Messaging.SingleEmailMessage createEmailMessage(Set<String> recipients, EmailTemplate template, VOR__c vorRec, WorkOrder jobCard, Account serviceCenter, Vehicle vehicle) {
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(new List<String>(recipients));
       //mail.setToAddresses(new String[] {'ramarya077@gmail.com'});
       
        String subject;
                if (vorRec.VOR_Reason__c == 'Awaiting Diagnosis') {
                    subject = 'VOR Awaiting Diagnosis: ' +
                              (jobCard != null ? jobCard.WorkOrderNumber : '') +
                              ', ' +
                              (serviceCenter != null ? serviceCenter.Name : 'NA');
                }
                else if (vorRec.VOR_Reason__c == 'Awaiting Parts') {
                    subject = 'VOR Awaiting Parts: ' +
                              (jobCard != null ? jobCard.WorkOrderNumber : '') +
                              ', ' +
                              (serviceCenter != null ? serviceCenter.Name : 'NA');
                }
                else {
                    subject = 'VOR Notification: ' + vorRec.Name;
                }

        mail.setSubject(subject);
        
        String body = template.Body != null ? template.Body : '';
        String htmlBody = template.HtmlValue != null ? template.HtmlValue : '';
        
        body = replaceVORPlaceholders(body, vorRec, jobCard, serviceCenter, vehicle);
        htmlBody = replaceVORPlaceholders(htmlBody, vorRec, jobCard, serviceCenter, vehicle);
        
        mail.setPlainTextBody(body);
        mail.setHtmlBody(htmlBody);
        mail.setSaveAsActivity(true);
        
        return mail;
    }
    
    private static String replaceVORPlaceholders(String emailBody, VOR__c vorRec, WorkOrder jobCard, Account serviceCenter, Vehicle vehicle) {
        if (emailBody == null) return '';
        
       /*emailBody = emailBody.replace('{!VOR__c.Name}', vorRec.Name != null ? vorRec.Name : '');
        emailBody = emailBody.replace('{!VOR__c.VOR_Reason__c}', vorRec.VOR_Reason__c != null ? vorRec.VOR_Reason__c : '');
        emailBody = emailBody.replace('{!VOR__c.Job_Card__r.WorkOrderNumber}', jobCard != null && jobCard.WorkOrderNumber != null ? jobCard.WorkOrderNumber : '');
        emailBody = emailBody.replace('{!VOR__c.Service_Center__r.Name}', serviceCenter != null && serviceCenter.Name != null ? serviceCenter.Name : '');
        /*emailBody = emailBody.replace('{!VOR__c.Purchase_Order__c.ProductRequestNumber}', purchaseOrder != null && purchaseOrder.ProductRequestNumber != null ? purchaseOrder.ProductRequestNumber : ''); */
        emailBody = emailBody.replace('{!VOR__c.Vehicle__r.VehicleIdentificationNumber}', vehicle != null && vehicle.VehicleIdentificationNumber != null ? vehicle.VehicleIdentificationNumber : '');
        emailBody = emailBody.replace('{!VOR__c.Id}', vorRec.Id != null ? vorRec.Id : '');
        
        return emailBody;
    }
    
    
}