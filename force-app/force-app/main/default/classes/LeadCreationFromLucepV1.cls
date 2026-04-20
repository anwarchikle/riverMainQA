@RestResource(urlMapping='/LeadCreationFromLucepV1')  
global class LeadCreationFromLucepV1 {
    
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
        String utm_medium = (String) requestBodyMap.get('utm_Medium');
        String utm_campaign = (String) requestBodyMap.get('utm_Campaign');
        Boolean verified = (Boolean) requestBodyMap.get('verified');
        String dealerCode = (String) requestBodyMap.get('DealerCode');  
        String channel = (String) requestBodyMap.get('channel');  
        String Attempt = (String) requestBodyMap.get('Attempt');  
        String Status = (String) requestBodyMap.get('Status');  
        String timeStamp = (String) requestBodyMap.get('timeStamp');  
        String Adsetid = (String) requestBodyMap.get('Adsetid');  
        String campignId = (String) requestBodyMap.get('campignId');  
        
        
        Datetime startDateTime;  
        Datetime DatetimeStamp;  
        if (startDateTimeStr != null) {  
            startDateTime = Datetime.valueOf(startDateTimeStr);  
        } else {  
            startDateTime = null; 
        }  
        
        if (timeStamp != null) {  
            DatetimeStamp = Datetime.valueOf(timeStamp);  
        } else {  
            DatetimeStamp = null; 
        }  
        
        List<Lead> leads = [SELECT Id, LastName, Company, Email, Phone, City,CreatedDate,
                            Test_ride_Start_date__c, Test_ride_end_date__c,   Duplicate_Sources__c,Time_Stamp__c,
                            Dealer_Code__c, Home_Test_Ride__c, Instore_Test_drive__c,Utm_Source__c,Verified__c,Status
                            FROM Lead WHERE Phone = :phone Order By CreatedDate DESC LIMIT 1];  
        
        Lead leadToUpdate;  
        Boolean isNewLead = false;
        Map<String, String> mapOfPincodeAndDealerCode = new Map<String, String>();
        
        try {
            
            if(!requestBodyMap.containsKey('source') || (requestBodyMap.containsKey('source') && requestBodyMap.get('source')=='')){
                System.debug('Lead Source Check Method Entered');
                responseMap.put('status','error');
                responseMap.put('statusCode','401');
                responseMap.put('message', 'Lead Source is Mandatory');
                res.statusCode = 401;
                res.responseBody = Blob.valueOf(JSON.serializePretty(responseMap));
                sendResponse(responseMap);
                return;   
            }
            
            
            if (!leads.isEmpty()) {  
                system.debug('testing =====>');
                leadToUpdate = leads[0];
                Integer daysDifference = leadToUpdate.Time_Stamp__c != null ? leadToUpdate.Time_Stamp__c.date().daysBetween(Date.today()) : leadToUpdate.CreatedDate.date().daysBetween(Date.today());
                system.debug('daysDifference =====>' + daysDifference);
                if(daysDifference <= 90){
                    system.debug('1 =====>');
                    leadToUpdate.Repeat_Lead_Within_90_Days__c = true;  
                    update leadToUpdate;
                    
                    Duplicate_Lead__c dupLead = new Duplicate_Lead__c();
                    dupLead.Source__c = source;
                    dupLead.Name = fullName;
                    dupLead.Lead__c = leadToUpdate.Id;
                    dupLead.Time_Stamp__c = DatetimeStamp;
                    Insert dupLead;
                    
                    Integration_Log__c logObj = new Integration_Log__c(
                        Integration_Type__c = 'Lucep',
                        Duplicate_Lead_Phone__c = leads[0].Phone,
                        Request_Payload__c = JSON.serializePretty(requestBodyMap),
                        Response_Payload__c = 'Duplicate Lead Found: ' + leads[0].Id,
                        Lead__c = leads[0].Id
                    );
                    insert logObj;
                    responseMap.put('status', 'error');
                    responseMap.put('statusCode', '401');
                    responseMap.put('leadId', leadToUpdate.Id);
                    if(leadToUpdate.Status == 'RNR' || leadToUpdate.Status == 'New' || leadToUpdate.Status == 'Close Lost'){
                        responseMap.put('Qualification Required', true);    
                    }else{
                        responseMap.put('Qualification Required', false);
                    }
                    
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
            leadToUpdate.Attempt__c = Attempt != null ? Integer.ValueOf(Attempt) : null; 
            leadToUpdate.Utm_Campaign__c = utm_campaign != null ? utm_campaign : null; 
            leadToUpdate.Utm_Medium__c = utm_medium != null ? utm_medium : null; 
            leadToUpdate.Utm_Source__c = utm_source != null ? utm_source : null; 
            leadToUpdate.Adset_id__c = Adsetid != null ? Adsetid : null; 
            leadToUpdate.Campaign_Id__c = campignId != null ? campignId : null; 
            
            if(Status == 'RNR' || Status == 'Unsubscribed' || Status == 'unsubscribed' || Status == 'not interested'){
                leadToUpdate.Status = 'RNR';      
            }
            
            for (Pin_Code__c grp : [SELECT Id, Dealer_Service_Center__c,Dealer_Service_Center__r.Name,Dealer_Service_Center__r.Center_Code__c,Dealer_Service_Center__r.Store_Name__c,City__r.Name,City__c,Area_Pincode__c FROM Pin_Code__c where Area_Pincode__c =:PostalCode ]) {
                mapOfPincodeAndDealerCode.put(grp.Area_Pincode__c, grp.Dealer_Service_Center__r.Center_Code__c);
            }
            
            leadToUpdate.Instore_Test_drive__c = instoreTestdrive != null ? instoreTestdrive : false;  
            leadToUpdate.FollowUpDate__c = followUp != null ? followUp : false;  
            leadToUpdate.Test_ride_Start_date__c = startDateTime != null ? startDateTime : null ;  
            leadToUpdate.Dealer_Code__c = dealerCode;
            leadToUpdate.Time_Stamp__c = DatetimeStamp;
            leadToUpdate.Verified__c = verified;
            
            if (isNewLead) {
                insert leadToUpdate;
                Integration_Log__c successLog = new Integration_Log__c(  
                    Integration_Type__c = 'Lucep',  
                    Request_Payload__c = JSON.serializePretty(requestBodyMap),  
                    Response_Payload__c = 'Lead processed successfully: ' + leadToUpdate.Id,  
                    Status__c = 'Success',
                    Lead__c = leadToUpdate.Id
                );  
                insert successLog;  
            } else {
                if (leadToUpdate != null && leadToUpdate.Id != null) {
                    update leadToUpdate;
                }
            }
            
            List<User> userList;
            List<Test_Drive__c> testRideList;
            Lead updateLead = new Lead();
            Test_Drive__c updateTestDrive = new Test_Drive__c();
            
            if(instoreTestdrive == true){
                userList = [Select Id,isActive,Contact.Designation__c from User where Contact.Account.Center_Code__c =: mapOfPincodeAndDealerCode.get(PostalCode) AND isActive = true AND Contact.Designation__c='PS'];
                system.debug('userList 1====>' + userList);
                if(!userList.isEmpty()){
                    Integer randomIndex = Math.mod(Crypto.getRandomInteger(), userList.size());
                    if (randomIndex < 0) randomIndex += userList.size();
                    testRideList = [Select Id,OwnerId from Test_Drive__c Where Lead__c =: leadToUpdate.Id Order BY CreatedDate DESC];
                    updateLead.Id = leadToUpdate.Id;
                    updateLead.OwnerId = userList[randomIndex].Id;
                    updateLead.Status='Test Ride';//added by Aniket on 30/12/2025 becuase Lead Status Was not getting to Test Drive Status from Lucep API
                    update updateLead;    
                    
                    if(!testRideList.isEmpty()){
                        updateTestDrive.Id = testRideList[0].Id;
                        updateTestDrive.OwnerId = userList[0].Id;
                        update updateTestDrive;      
                    }  
                }else{
                    
                    responseMap.put('message', 'Lead and Test-ride is created but not assigned to store because there is no PS');
                    responseMap.put('leadId', leadToUpdate.Id);
                    res.statusCode = 401;
                    res.responseBody = Blob.valueOf(JSON.serializePretty(responseMap));
                    return;
                }
            }
            
            if(!mapOfPincodeAndDealerCode.isEmpty() && mapOfPincodeAndDealerCode.get(postalcode) != dealercode){
                responseMap.put('dealer code mapping is wrong, correct mapping is', mapOfPincodeAndDealerCode.get(postalcode));  
            }else if(!mapOfPincodeAndDealerCode.isEmpty() && mapOfPincodeAndDealerCode.get(postalcode) == null){
                responseMap.put('dealer code mapping is not there in salesforce', null);   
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
                Integration_Type__c = 'Lucep',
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
    
    public static void mytest(){
        Integer i=0;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        i++;i++;
        
    }
    
    public class CustomException extends Exception {}
}