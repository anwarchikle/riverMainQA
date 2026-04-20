@RestResource(urlMapping='/LeadCreationFromLucep')  
global class LeadCreationFromLucep {
    
    @HttpPost  
    global static void LeadFromLucep() {  
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;  
        
        String requestBody = req.requestBody.toString(); 
        System.debug('requestBody == >'+requestBody);
        Map<String, Object> requestBodyMap = (Map<String, Object>) JSON.deserializeUntyped(requestBody); 
        Map<String, Object> responseMap = new Map<String, Object>();
        
        String fullName = (String) requestBodyMap.get('FullName');  
        String email = (String) requestBodyMap.get('Email');  
        String phone = (String) requestBodyMap.get('Phone');  
        String postalCode = String.valueOf(requestBodyMap.get('PostalCode')); 
        String source = String.valueOf(requestBodyMap.get('source')); 
        
        Boolean followUp = (Boolean) requestBodyMap.get('followUp');
        Boolean instoreTestdrive = (Boolean) requestBodyMap.get('InstoreTestdrive');
        String startDateTimeStr = (String) requestBodyMap.get('startDateTimeStr');
        
        String utm_source = (String) requestBodyMap.get('utm_source');
        Boolean verified = (Boolean) requestBodyMap.get('verified');
        String dealerCode = (String) requestBodyMap.get('DealerCode');  
        String channel = (String) requestBodyMap.get('channel');  
        Integer Attempt = (Integer) requestBodyMap.get('Attempt');  
        String Status = (String) requestBodyMap.get('Status');  
        
        Datetime startDateTime;  
        if (startDateTimeStr != null) {  
            startDateTime = Datetime.valueOf(startDateTimeStr);  
        } else {  
            startDateTime = null; 
        }  
        
        List<Lead> leads = [SELECT Id, LastName, Company, Email, Phone, City,CreatedDate,
                            Test_ride_Start_date__c, Test_ride_end_date__c,   Duplicate_Sources__c,
                            Dealer_Code__c, Home_Test_Ride__c, Instore_Test_drive__c,Utm_Source__c,Verified__c,Status
                            FROM Lead WHERE Phone = :phone Order By CreatedDate DESC LIMIT 1];  
        
        Lead leadToUpdate;  
        Boolean isNewLead = false;
        Map<String, String> mapOfPincodeAndDealerCode = new Map<String, String>();
        try {
            if (!leads.isEmpty()) {  
                leadToUpdate = leads[0];  
                Integer daysDifference = leadToUpdate.CreatedDate.date().daysBetween(Date.today());
                if(daysDifference <= 90){
                    leadToUpdate.Repeat_Lead_Within_90_Days__c = true;  
                    leadToUpdate.Duplicate_Sources__c = leadToUpdate.Duplicate_Sources__c != null ? leadToUpdate.Duplicate_Sources__c + ' - ' + source : source;  
                    update leadToUpdate;
                    
                    Integration_Log__c logObj = new Integration_Log__c(
                        Integration_Type__c = 'Lead Creation',
                        Duplicate_Lead_Phone__c = leads[0].Phone,
                        Request_Payload__c = JSON.serializePretty(requestBodyMap),
                        Response_Payload__c = 'Duplicate Lead Found: ' + leads[0].Id,
                        Lead__c = leads[0].Id
                    );
                    insert logObj;
                    responseMap.put('status', 'error');
                    responseMap.put('statusCode', '401');
                    responseMap.put('message', 'Lead Already Exists And Is Under 90 Days');
                    res.statusCode = 401;
                    res.responseBody = Blob.valueOf(JSON.serializePretty(responseMap));
                    return;
                }
                else{
                    leadToUpdate = new Lead();  
                    isNewLead = true;
                    leadToUpdate.LeadSource = source;
                }
            } 
            else {  
                leadToUpdate = new Lead();  
                isNewLead = true;
                leadToUpdate.LeadSource = source;
            }  
            
            leadToUpdate.LastName = fullName;  
            leadToUpdate.Company = fullName;  
            leadToUpdate.Email = email != null ? email : null;  
            leadToUpdate.Phone = phone;  
            leadToUpdate.PostalCode = postalCode;  
            leadToUpdate.channel__c = channel != null ? channel: '' ;  
            leadToUpdate.Attempt__c = Attempt; 
            if(Status == 'RNR' || Status == 'Unsubscried'){
                leadToUpdate.Status = 'RNR';      
            }
            
            leadToUpdate.Instore_Test_drive__c = instoreTestdrive != null ? instoreTestdrive : false;  
            leadToUpdate.FollowUpDate__c = followUp != null ? followUp : false;  
            leadToUpdate.Test_ride_Start_date__c = startDateTime != null ? startDateTime : null ;  
            leadToUpdate.Dealer_Code__c = dealerCode;
            leadToUpdate.Utm_Source__c = utm_source;
            leadToUpdate.Verified__c = verified;
            
            if (isNewLead) {
                insert leadToUpdate;
                Integration_Log__c successLog = new Integration_Log__c(  
                    Integration_Type__c = 'Lead Creation',  
                    Request_Payload__c = JSON.serializePretty(requestBodyMap),  
                    Response_Payload__c = 'Lead processed successfully: ' + leadToUpdate.Id,  
                    Status__c = 'Success',
                    Lead__c = leadToUpdate.Id
                );  
                insert successLog;  
                
                
                List<User> userList;
                List<Test_Drive__c> testRideList;
                Lead updateLead = new Lead();
                Test_Drive__c updateTestDrive = new Test_Drive__c();
                
                if(!mapOfPincodeAndDealerCode.isEmpty() && mapOfPincodeAndDealerCode.get(postalcode) == dealercode){
                    responseMap.put('mapping is correct', mapOfPincodeAndDealerCode.get(postalcode));  
                    if(instoreTestdrive == true){
                        userList = [Select Id from User where Contact.Account.Center_Code__c =: dealercode AND isActive = true];
                        system.debug('userList 1====>' + userList);
                        testRideList = [Select Id,OwnerId from Test_Drive__c Where Lead__c =: leadToUpdate.Id Order BY CreatedDate DESC];
                        updateLead.Id = leadToUpdate.Id;
                        updateLead.OwnerId = userList[0].Id;
                        update updateLead;    
                        
                        if(!testRideList.isEmpty()){
                            updateTestDrive.Id = testRideList[0].Id;
                            updateTestDrive.OwnerId = userList[0].Id;
                            update updateTestDrive;      
                        }  
                    }
                }
            } else {
                if (leadToUpdate != null && leadToUpdate.Id != null) {
                    update leadToUpdate;
                }
            }
            System.debug('leadToUpdate ===> ' + leadToUpdate);
            responseMap.put('status', 'Success');
            responseMap.put('statusCode', '200');
            responseMap.put('message', 'New Lead Created');
            responseMap.put('leadId', leadToUpdate.Id);
            sendResponse(responseMap);
            res.statusCode = 200;
            res.responseBody = Blob.valueOf(JSON.serializePretty(responseMap));
            return;
            
        } 
        catch(Exception e) {
            responseMap.put('status', 'Error');
            responseMap.put('statusCode', '400');
            responseMap.put('message', e.getMessage());
            responseMap.put('lineNumber', e.getLineNumber());
            
            insert new Integration_Log__c(
                Integration_Type__c = 'Lead Creation',
                Request_Payload__c  = JSON.serializePretty(requestBodyMap),            
                Response_Payload__c = 'Error: ' + e.getMessage(),
                Error_Message__c    = 'Exception: ' + e.getMessage() + ' at line: ' + e.getLineNumber(),
                Status__c           = 'Failed'
            );
            
            system.debug('message  ======>'+ e.getMessage() + 'lineNumber ======>'+ e.getLineNumber());
            sendResponse(responseMap);
            res.statusCode = 400;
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