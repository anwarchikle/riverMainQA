/**
 * @description       : 
 * @author            : Aniket Karmakar
 * @group             : 
 * @last modified on  : 12-02-2025
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public class FeedbackReportController {
     /*public class ReportRow {
        @AuraEnabled public String feedbackName;
        @AuraEnabled public String feedbackId;
        @AuraEnabled public String status;
        @AuraEnabled public String serviceCenter;
        @AuraEnabled public String city;
        @AuraEnabled public String workOrderNumber;
        @AuraEnabled public String jobType;
        @AuraEnabled public String serviceAdvisor;
 
        @AuraEnabled public String q1;
        @AuraEnabled public String q2;
        @AuraEnabled public String q3;
        @AuraEnabled public String q4;
        @AuraEnabled public String q5;
        @AuraEnabled public String q6;
        @AuraEnabled public String q7;
    }*/
 
    @AuraEnabled(cacheable=true)
public static List<Map<String,Object>> getFeedbackReport() {
    
    // System.debug('month==>'+month);
    // System.debug('startDate===>'+startDate);
    // System.debug('endDate===>'+endDate);

     String query = ' SELECT Id, Name, Response_Status__c, '+
               'Job_Card__r.WorkOrderNumber, '+
               'Job_Card__r.RR_Job_Type__c, '+
               'Job_Card__r.Service_Center__r.Name, '+
               'Job_Card__r.Account.Name, Job_Card__r.RR_Service_Advisor__r.Name, '+
               'Job_Card__r.City__r.Name, '+
               '(SELECT Question__c, Answer__c FROM Feedback_Response_Answers__r) '+
               'FROM Feedback_Response__c '+
               'WHERE ';

      List<String> conditions = new List<String>();

    //   if(!String.isBlank(month)){

    //   }   

    List<Feedback_Response__c> responses = [
        SELECT Id, Name, Response_Status__c,
               Job_Card__r.WorkOrderNumber,
               Job_Card__r.RR_Job_Type__c,
               Job_Card__r.Service_Center__r.Name,
               Job_Card__r.Account.Name, Job_Card__r.RR_Service_Advisor__r.Name,
               Job_Card__r.City__r.Name,
               (SELECT Question__c, Answer__c FROM Feedback_Response_Answers__r)
        FROM Feedback_Response__c
        WHERE Response_Status__c = 'Submitted' AND Name_Of_Form__c = 'PSF' /*AND Id='a2pBh0000002f3tIAA'*/
        LIMIT 500
    ];

    List<Map<String,Object>> reportData = new List<Map<String,Object>>();

    for (Feedback_Response__c res : responses) {
        Map<String,Object> row = new Map<String,Object>();
        row.put('feedbackName', res.Name);
        row.put('feedbackId', res.Id);
        row.put('status', res.Response_Status__c);
        row.put('serviceCenter', res.Job_Card__r.Account.Name);
        row.put('city', res.Job_Card__r.City__r.Name);
        row.put('workOrderNumber', res.Job_Card__r.WorkOrderNumber);
        row.put('jobType', res.Job_Card__r.RR_Job_Type__c);
        row.put('serviceAdvisor', res.Job_Card__r.RR_Service_Advisor__r.Name);

        
        for (Feedback_Response_Answers__c ans : res.Feedback_Response_Answers__r) {
            row.put(ans.Question__c, ans.Answer__c);
        }

        reportData.add(row);
    }

    return reportData;
}

//     @AuraEnabled(cacheable = true)
// public static String getFeedbackReportCSV() {
//     List<Feedback_Response__c> responses = [
//         SELECT Id, Name, Response_Status__c,
//                Job_Card__r.WorkOrderNumber,
//                Job_Card__r.RR_Job_Type__c,
//                Job_Card__r.Service_Center__r.Name,
//                Job_Card__r.Account.Name, Job_Card__r.RR_Service_Advisor__r.Name,
//                Job_Card__r.City__r.Name,
//                (SELECT Question__c, Answer__c FROM Feedback_Response_Answers__r)
//         FROM Feedback_Response__c
//         WHERE Response_Status__c = 'Submitted' AND Name_Of_Form__c = 'PSF' /*AND Form_Name__c !='Service Feedback'/*AND Id='a2pBh0000002f3tIAA'*/
//         LIMIT 500
//     ];

//     Set<String> questionHeadersSet = new Set<String>();
//     for (Feedback_Response__c res : responses) {
//         for (Feedback_Response_Answers__c ans : res.Feedback_Response_Answers__r) {
//             questionHeadersSet.add(ans.Question__c);
//         }
//     }

//     List<String> questionHeaders = new List<String>(questionHeadersSet);
//     questionHeaders.sort(); 

    
//     List<String> csvLines = new List<String>();

   
//     List<String> headers = new List<String>{
//         'Feedback Name','Feedback Id','Status','Service Center','City','Work Order','Job Type','Service Advisor'
//     };
//     headers.addAll(questionHeaders); 
//     csvLines.add(String.join(headers, ','));

//     // CSV Rows
//     for (Feedback_Response__c res : responses) {
//         Map<String, String> ansMap = new Map<String, String>();
//         for (Feedback_Response_Answers__c ans : res.Feedback_Response_Answers__r) {
//             ansMap.put(ans.Question__c, ans.Answer__c);
//         }
//          System.debug('ansMap==>'+ansMap);

//         List<String> rowValues = new List<String>{
//             res.Name,
//             res.Id,
//             res.Response_Status__c,
//             res.Job_Card__r.Account.Name,
//             res.Job_Card__r.City__r.Name,
//             res.Job_Card__r.WorkOrderNumber,
//             res.Job_Card__r.RR_Job_Type__c,
//             res.Job_Card__r.RR_Service_Advisor__r.Name
//         };

       
//         for (String q : questionHeaders) {
//             rowValues.add(ansMap.containsKey(q) ? ansMap.get(q) : '');
//         }

       
//         List<String> escapedValues = new List<String>();
//         for (String val : rowValues) {
//             escapedValues.add('"' + (val != null ? val.replace('"','""') : '') + '"');
//         }

//         csvLines.add(String.join(escapedValues, ','));
//     }
   

//     return EncodingUtil.base64Encode(Blob.valueOf(String.join(csvLines, '\n')));
// } 

@AuraEnabled
public static String getFeedbackReportCSV(List<Map<String, Object>> pageData) {

    if (pageData == null || pageData.isEmpty()) {
        return null;
    }

    // Extract dynamic question columns
    Set<String> questionHeadersSet = new Set<String>();

    for (Map<String, Object> row : pageData) {
        for (String key : row.keySet()) {
            if (!key.startsWith('feedback') &&
                key != 'status' &&
                key != 'serviceCenter' &&
                key != 'city' &&
                key != 'workOrderNumber' &&
                key != 'jobType' &&
                key != 'serviceAdvisor') {

                questionHeadersSet.add(key);
            }
        }
    }

    List<String> questionHeaders = new List<String>(questionHeadersSet);
    questionHeaders.sort();


    // Standard headers
    List<String> headers = new List<String>{
        'Feedback Name','Feedback Id','Status','Service Center','City','Work Order','Job Type','Service Advisor'
    };
    headers.addAll(questionHeaders);

    List<String> csvLines = new List<String>();
    csvLines.add(String.join(headers, ','));


    // Add rows
    for (Map<String, Object> row : pageData) {
        List<String> rowValues = new List<String>{
            (String)row.get('feedbackName'),
            (String)row.get('feedbackId'),
            (String)row.get('status'),
            (String)row.get('serviceCenter'),
            (String)row.get('city'),
            (String)row.get('workOrderNumber'),
            (String)row.get('jobType'),
            (String)row.get('serviceAdvisor')
        };

        for (String q : questionHeaders) {
            rowValues.add((String) row.get(q));
        }

        List<String> escaped = new List<String>();
        for (String val : rowValues) {
            escaped.add('"' + (val != null ? val.replace('"','""') : '') + '"');
        }

        csvLines.add(String.join(escaped, ','));
    }

    return EncodingUtil.base64Encode(Blob.valueOf(String.join(csvLines, '\n')));
}


@AuraEnabled
public static List<Map<String,Object>> getFeedbackReportFiltered(String filterType,String monthName,String startDate,String endDate){
    Map<String,Integer> monthNameMap = new Map<String,Integer>();
    monthNameMap.put('January',01);
    monthNameMap.put('February',02);
    monthNameMap.put('March',03);
    monthNameMap.put('April',04);
    monthNameMap.put('May',05);
    monthNameMap.put('June',06);
    monthNameMap.put('July',07);
    monthNameMap.put('January',08);
    monthNameMap.put('January',09);
    monthNameMap.put('January',10);
    monthNameMap.put('January',11);
    monthNameMap.put('January',12);



    try{
        List<String> conditions = new List<String>();

    // Always required
    conditions.add('Response_Status__c = \'Submitted\'');
    conditions.add('Name_Of_Form__c = \'PSF\'');
    //conditions.add('Form_Name__c != \'Service Feedback\'');

    // Month Filter
    if(filterType == 'Month' && !String.isBlank(monthName)) {

        Integer monthNum = Date.valueOf('2025-' + monthNameMap.get(monthName) + '-01').month();
        System.debug('monthNum===>'+monthNum);

        conditions.add('CALENDAR_MONTH(Opened_Date_Time__c) = ' + monthNum);
        conditions.add('CALENDAR_YEAR(Opened_Date_Time__c) = ' + Date.today().year());
    }

    // Range Filter
    if(filterType == 'Range' && !String.isBlank(startDate) && !String.isBlank(endDate)) {
        String startDt = startDate + 'T00:00:00Z';
        String endDt   = endDate + 'T23:59:59Z';

        conditions.add('Opened_Date_Time__c >= ' + startDt);
        conditions.add('Opened_Date_Time__c <= ' + endDt);
    }

    String whereClause = ' WHERE ' + String.join(conditions, ' AND ');

    String finalQuery = 
        'SELECT Id, Name, Response_Status__c,'+
        ' Job_Card__r.WorkOrderNumber,'+
        ' Job_Card__r.RR_Job_Type__c,'+
        ' Job_Card__r.Service_Center__r.Name,'+
        ' Job_Card__r.Account.Name,'+
        ' Job_Card__r.RR_Service_Advisor__r.Name,'+
        ' Job_Card__r.City__r.Name,'+
        ' (SELECT Question__c, Answer__c FROM Feedback_Response_Answers__r)'+
        ' FROM Feedback_Response__c ' +
        whereClause +
        ' LIMIT 500';

    System.debug('FINAL QUERY => ' + finalQuery);

    List<Feedback_Response__c> responses = Database.query(finalQuery);
    System.debug('responses===>'+responses);

    List<Map<String,Object>> result = new List<Map<String,Object>>();

    for (Feedback_Response__c res : responses) {
        Map<String,Object> row = new Map<String,Object>();
        row.put('feedbackName', res.Name);
        row.put('feedbackId', res.Id);
        row.put('status', res.Response_Status__c);
        row.put('serviceCenter', res.Job_Card__r.Account.Name);
        row.put('city', res.Job_Card__r.City__r.Name);
        row.put('workOrderNumber', res.Job_Card__r.WorkOrderNumber);
        row.put('jobType', res.Job_Card__r.RR_Job_Type__c);
        row.put('serviceAdvisor', res.Job_Card__r.RR_Service_Advisor__r.Name);

        for (Feedback_Response_Answers__c ans : res.Feedback_Response_Answers__r) {
            row.put(ans.Question__c, ans.Answer__c);
        }

        result.add(row);
    }

    return result;
}catch(Exception e){
   System.debug('Error Occured===>'+e.getMessage());
   System.debug('Error Line Number Is===>'+e.getLineNumber());
   return null;

    }
}

}