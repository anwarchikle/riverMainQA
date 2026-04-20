@RestResource(urlMapping='/LeadUpdationFromLucep')  
global class LeadUpdationFromLucep {
    
    @HttpPost  
    global static void LeadFromLucep() {  
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;  
        
        String requestBody = req.requestBody.toString(); 
        System.debug('requestBody == >'+requestBody);
        Map<String, Object> requestBodyMap = (Map<String, Object>) JSON.deserializeUntyped(requestBody); 
        Map<String, Object> responseMap = new Map<String, Object>();
        
        String leadId = (String) requestBodyMap.get('leadId');  
        String source = String.valueOf(requestBodyMap.get('source')); 
        
        Boolean verified = (Boolean) requestBodyMap.get('verified');
        Boolean followUp = (Boolean) requestBodyMap.get('followUp');
        Boolean instoreTestdrive = (Boolean) requestBodyMap.get('InstoreTestdrive');
        String startDateTimeStr = (String) requestBodyMap.get('startDateTimeStr');
        
        String channel = (String) requestBodyMap.get('channel');  
        Integer Attempt = (Integer) requestBodyMap.get('Attempt');  
        String Status = (String) requestBodyMap.get('Status');  
        String timeStamp = (String) requestBodyMap.get('timeStamp');  
        String Adsetid = (String) requestBodyMap.get('Adsetid');  
        String campignId = (String) requestBodyMap.get('campignId');  
        
        Datetime startDateTime;  
        Datetime DatetimeStamp;  
        if(startDateTimeStr != null) {  
            startDateTime = Datetime.valueOf(startDateTimeStr);  
        }else {  
            startDateTime = null; 
        }
        
        if(timeStamp != null) {  
            DatetimeStamp = Datetime.valueOf(timeStamp);  
        }else {  
            DatetimeStamp = null; 
        }  
        
        List<Lead> leads = [SELECT Id, LastName, Company, Email, Phone, City,CreatedDate,
                            Test_ride_Start_date__c, Test_ride_end_date__c,   Duplicate_Sources__c,Time_Stamp__c,
                            Dealer_Code__c, Home_Test_Ride__c, Instore_Test_drive__c,Utm_Source__c,Verified__c,Status
                            FROM Lead WHERE Id = :leadId LIMIT 1];  
        
        Lead leadToUpdate;  
        try {
            if (!leads.isEmpty()) {
                leadToUpdate = leads[0];
                
                Integer daysDifference =
                    leadToUpdate.Time_Stamp__c != null
                    ? leadToUpdate.Time_Stamp__c.date().daysBetween(Date.today())
                    : leadToUpdate.CreatedDate.date().daysBetween(Date.today());
                
                if (daysDifference <= 90) {
                    
                    leadToUpdate.Repeat_Lead_Within_90_Days__c = true;
                    leadToUpdate.Duplicate_Sources__c =
                        String.isNotBlank(leadToUpdate.Duplicate_Sources__c)
                        ? leadToUpdate.Duplicate_Sources__c + ' - ' + source
                        : source;
                    
                    leadToUpdate.Time_Stamp__c = DatetimeStamp;
                    leadToUpdate.Verified__c = verified;
                    leadToUpdate.channel__c = channel;
                    leadToUpdate.Attempt__c = Attempt;
                    
                    if (Status == 'RNR' || Status == 'Unsubscried') {
                        leadToUpdate.Status = 'RNR';
                    }
                    
                    leadToUpdate.Instore_Test_drive__c =
                        instoreTestdrive != null ? instoreTestdrive : false;
                    
                    leadToUpdate.FollowUpDate__c =
                        followUp != null ? followUp : false;
                    
                    leadToUpdate.Test_ride_Start_date__c = startDateTime;
                    
                    update leadToUpdate;
                    
                    responseMap.put('status', 'Success');
                    responseMap.put('statusCode', 200);
                    responseMap.put('message', 'Lead Updated');
                    responseMap.put('leadId', leadToUpdate.Id);
                    
                    res.statusCode = 200;
                    res.responseBody = Blob.valueOf(JSON.serializePretty(responseMap));
                    return;
                }
                else {
                    responseMap.put('status', 'Failure');
                    responseMap.put('statusCode', 409);
                    responseMap.put('message', 'Lead older than 90 days');
                    responseMap.put('leadId', leadToUpdate.Id);
                    
                    res.statusCode = 409;
                    res.responseBody = Blob.valueOf(JSON.serializePretty(responseMap));
                    return;
                }
            }
            else {
                responseMap.put('status', 'Failure');
                responseMap.put('statusCode', 404);
                responseMap.put('message', 'Lead does not exist');
                
                res.statusCode = 404;
                res.responseBody = Blob.valueOf(JSON.serializePretty(responseMap));
                return;
            }
        }
        catch (Exception e) {
            responseMap.put('status', 'Error');
            responseMap.put('statusCode', 500);
            responseMap.put('message', e.getMessage());
            responseMap.put('lineNumber', e.getLineNumber());
            
            res.statusCode = 500;
            res.responseBody = Blob.valueOf(JSON.serializePretty(responseMap));
            return;
        }
        
    }
    
    private static void sendResponse(Map<String, Object> responseMap) {
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json');
        res.responseBody = Blob.valueOf(JSON.serializePretty(responseMap));
    }
    
    public class CustomException extends Exception {}
}