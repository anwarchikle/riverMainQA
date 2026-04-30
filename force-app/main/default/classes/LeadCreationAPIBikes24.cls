@RestResource(urlMapping='/LeadCreationAPIBikes24')
global class LeadCreationAPIBikes24 {
    
    @HttpPost
    global static void createLeadFromBikes24() {
        
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        
        String requestBody = req.requestBody.toString();
        Map<String, Object> requestBodyMap = (Map<String, Object>) JSON.deserializeUntyped(requestBody);
        Map<String, Object> responseMap = new Map<String, Object>();
        
        String fullName    = (String) requestBodyMap.get('FullName');
        String email       = (String) requestBodyMap.get('Email');
        String phone       = (String) requestBodyMap.get('Phone');
        String city        = (String) requestBodyMap.get('City');
        String postalCode  = String.valueOf(requestBodyMap.get('PostalCode'));
        String utm_source  = (String) requestBodyMap.get('utm_source');
        String Buying_Span  = (String) requestBodyMap.get('Buying_Span');
        
        
        String normalizedPhone = phone != null ? phone.replaceAll('[^0-9]', '') : null;
        
        if (normalizedPhone == null || normalizedPhone.length() != 10) {
            responseMap.put('status', 'Failed'); 
            responseMap.put('statusCode', '400');
            responseMap.put('message', 'Invalid phone number. It must be exactly 10 digits.');
            
            insertLog('Lead Creation', 'Invalid Phone', requestBodyMap, responseMap, 'Failed', null, null, null);
            
            sendResponse(responseMap, 400);
            return;
        }
        
        try {
            
            List<Lead> leadList = [SELECT Id, CreatedDate, IsConverted, ConvertedAccountId, PostalCode FROM Lead WHERE Phone = :normalizedPhone ORDER BY CreatedDate DESC LIMIT 1];
            if (leadList.isEmpty()) {
                Lead newLead = new Lead(
                    LastName     = fullName,
                    Company      = fullName,
                    Email        = email,
                    Phone        = normalizedPhone,
                    City         = city,
                    PostalCode   = postalCode,
                    LeadSource   = 'Online',
                    Secondary_Sources__c = 'Bike',
                    Utm_Source__c = utm_source,
                    Buying_Span__c = Buying_Span
                );
                system.debug('newLead ======>' + newLead);
                insert newLead;
                
                responseMap.put('status', 'Success');
                responseMap.put('statusCode', '200');
                responseMap.put('message', 'New Lead Created');
                responseMap.put('leadId', newLead.Id);
                
                insertLog('Lead Creation', 'New Lead', requestBodyMap, responseMap, 'Success', newLead.Id, null, null);
                
                sendResponse(responseMap, 200);
                return;
            }
            
            Lead existingLead = leadList[0];
            
            if (!existingLead.IsConverted) {
                
                Integer daysDiff = existingLead.CreatedDate.date().daysBetween(Date.today());
                
                if (daysDiff >= 90) {
                    Lead newLead = new Lead(
                        LastName     = fullName,
                        Company      = fullName,
                        Email        = email,
                        Phone        = normalizedPhone,
                        City         = city,
                        PostalCode   = postalCode,
                        LeadSource   = 'Online',
                        Utm_Source__c = utm_source,
                        Secondary_Sources__c = 'Bike'
                    );
                    insert newLead;
                    
                    responseMap.put('status', 'Error');
                    responseMap.put('statusCode', '400');
                    responseMap.put('message', 'Duplicate Lead Found');
                    responseMap.put('leadId', newLead.Id);
                    
                    insertLog('Lead Creation', 'New Lead after 90 days', requestBodyMap, responseMap, 'Success', newLead.Id, null, null);
                    
                    sendResponse(responseMap, 400);
                    return;
                } else {
                    
                    existingLead.LastName   = fullName;
                    existingLead.Company    = fullName;
                    existingLead.Email      = email;
                    existingLead.City       = city;
                    existingLead.PostalCode = postalCode;
                    existingLead.Status     = 'New';
                    
                    update existingLead;
                    
                    responseMap.put('status', 'Error');
                    responseMap.put('statusCode', '400');
                    responseMap.put('message', 'Duplicate Lead Found');
                    responseMap.put('leadId', existingLead.Id);
                    
                    insertLog('Lead Creation', 'Updated Existing Lead', requestBodyMap, responseMap, 'Success', existingLead.Id, null, null);
                    
                    sendResponse(responseMap, 400);
                    return;
                }
            }
            
            if (existingLead.IsConverted && existingLead.ConvertedAccountId != null) {
                
                if (existingLead.PostalCode != postalCode) {
                    
                    Opportunity newOpp = new Opportunity(
                        Name        = fullName,
                        AccountId   = existingLead.ConvertedAccountId,
                        StageName   = 'New',
                        CloseDate   = System.today().addDays(30),
                        Phone__c    = normalizedPhone,
                        LeadSource  = 'Online',
                        Lead_Secondary_Source__c = 'Bike'
                    );
                    
                    insert OpportunityTriggerHandler.getOwnerFromPincodeAndAssignToOpp(
                        new List<Opportunity>{newOpp},
                        postalCode
                    );
                    
                    responseMap.put('status', 'Error');
                    responseMap.put('statusCode', '400');
                    responseMap.put('message', 'Duplicate Lead Found');
                    responseMap.put('opportunityId', newOpp.Id);
                    
                    insertLog('Opportunity Creation', 'New Opportunity from Converted Lead', requestBodyMap, responseMap, 'Success', null, newOpp.Id, existingLead.ConvertedAccountId);
                    
                    sendResponse(responseMap, 400);
                    return;
                    
                } else {

                    List<Opportunity> oppList = [SELECT Id, StageName, AccountId FROM Opportunity WHERE AccountId = :existingLead.ConvertedAccountId ORDER BY CreatedDate DESC LIMIT 1];

                    if (!oppList.isEmpty() && (oppList[0].StageName == 'Drop Out' || oppList[0].StageName == 'Closed Won')) {

                        Opportunity newOpp = new Opportunity(
                            Name        = fullName,
                            AccountId   = existingLead.ConvertedAccountId,
                            StageName   = 'New',
                            CloseDate   = System.today().addDays(30),
                            Phone__c    = normalizedPhone,
                            LeadSource  = 'Online',
                            Lead_Secondary_Source__c = 'Bike'
                        );

                        insert OpportunityTriggerHandler.getOwnerFromPincodeAndAssignToOpp(
                            new List<Opportunity>{newOpp},
                            postalCode
                        );

                        responseMap.put('status', 'Error');
                        responseMap.put('statusCode', '400');
                        responseMap.put('message', 'Duplicate Lead Found');
                        responseMap.put('opportunityId', newOpp.Id);

                        insertLog('Opportunity Creation', 'New Opportunity after Drop Out/Closed Won', requestBodyMap, responseMap, 'Success', null, newOpp.Id, existingLead.ConvertedAccountId);

                        sendResponse(responseMap, 400);
                        return;

                    } else if (!oppList.isEmpty()) {

                        Opportunity opp = oppList[0];
                        opp.StageName = 'New';
                        opp.Phone__c  = normalizedPhone;
                        update opp;

                        responseMap.put('status', 'Error');
                        responseMap.put('statusCode', '400');
                        responseMap.put('message', 'Duplicate Lead Found');
                        responseMap.put('opportunityId', opp.Id);

                        insertLog('Opportunity Creation', 'Updated Existing Opportunity', requestBodyMap, responseMap, 'Success', null, opp.Id, existingLead.ConvertedAccountId);

                        sendResponse(responseMap, 400);
                        return;

                    } else {

                        responseMap.put('status', 'Error');
                        responseMap.put('statusCode', '400');
                        responseMap.put('message', 'Duplicate Lead Found');

                        insertLog('Opportunity Creation', 'Duplicate Postal Code', requestBodyMap, responseMap, 'Failed', null, null, existingLead.ConvertedAccountId);

                        sendResponse(responseMap, 400);
                        return;
                    }
                }
            }
            
        } catch (Exception e) {
            
            responseMap.put('status', 'Error');
            responseMap.put('statusCode', '500');
            responseMap.put('message', e.getMessage());
            responseMap.put('line', e.getLineNumber());
            
            insert new Integration_Log__c(
                Integration_Type__c = 'Lead Creation',
                DML__c = 'Exception',
                Request_Payload__c = JSON.serializePretty(requestBodyMap),
                Responses__c = JSON.serializePretty(responseMap),
                Response_Payload__c = 'Error: ' + e.getMessage(),
                Error_Message__c = e.getMessage() + ' at line ' + e.getLineNumber() + ' in class ' + e.getTypeName(),
                Status__c = 'Failed'
            );
            
            sendResponse(responseMap, 500);
        }
    }
    
    private static void sendResponse(Map<String, Object> responseMap, Integer statusCode) {
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json');
        res.statusCode = statusCode;
        res.responseBody = Blob.valueOf(JSON.serializePretty(responseMap));
    }
    
    private static void insertLog(String type,String dml,Map<String, Object> requestMap,Map<String, Object> responseMap,String status,Id leadId,Id oppId,Id accId) {
        insert new Integration_Log__c(
            Integration_Type__c = type,
            DML__c = dml,
            Request_Payload__c = JSON.serializePretty(requestMap),
            Responses__c = JSON.serializePretty(responseMap),
            Response_Payload__c = JSON.serializePretty(responseMap),
            Status__c = status,
            Lead__c = leadId,
            Opportunity__c = oppId,
            Account__c = accId
        );
    }
}