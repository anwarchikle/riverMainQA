@RestResource(urlMapping='/process_ivr')
global class IVROzonetelAPI {
    @HttpPost
    global static void processOzonetelIVR(){
        RestRequest req = RestContext.request;  
        RestResponse res = RestContext.response; 
        
        String requestBody = req.requestBody.toString();  
        Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(requestBody);  
        
        System.debug('Request Body from Ozonetel ===>'+requestMap);
        
        Lead l;
        String PhoneNumber;
        User u;
        String dailClicked;
        System.debug('PhoneNumber===> ' + PhoneNumber);
        
        Set<String> channelPicklistValues = new Set<String>();
        try{
            if(!requestMap.containsKey('leadId')){
                res.responseBody = responseHandler('Lead Id is Mantarory',false);    
                res.statusCode = 400;

                Integration_log__c logObj = new Integration_log__c();
                logObj.Integration_Type__c = 'IVR';
                logObj.Request_Payload__c = requestBody ;
                logObj.Response_Payload__c = res.responseBody != null ? res.responseBody.toString() : null;
                logObj.Status__c = 'Failed';
                insert logObj;
                
                return;
            }
            
            if(!requestMap.containsKey('is_lost')){
                res.responseBody = responseHandler('is_lost field is Mantarory',false);    
                res.statusCode = 400;

                Integration_log__c logObj = new Integration_log__c();
                logObj.Integration_Type__c = 'IVR';
                logObj.Request_Payload__c = requestBody ;
                logObj.Response_Payload__c = res.responseBody != null ? res.responseBody.toString() : null;
                logObj.Status__c = 'Failed';
                insert logObj;

                return;
            }

<<<<<<< HEAD
            // if(!requestMap.containsKey('dailClicked')){
            //     res.responseBody = responseHandler('dailClicked field is Mantarory',false);    
            //     res.statusCode = 400;

            //     Integration_log__c logObj = new Integration_log__c();
            //     logObj.Integration_Type__c = 'IVR';
            //     logObj.Request_Payload__c = requestBody ;
            //     logObj.Response_Payload__c = res.responseBody != null ? res.responseBody.toString() : null;
            //     logObj.Status__c = 'Failed';
            //     insert logObj;

            //     return;
            // }
            
            PhoneNumber = (String) requestMap.get('leadId');
            dailClicked = '1'; //(String) requestMap.get('dailClicked');
=======
            if(!requestMap.containsKey('dailClicked')){
                res.responseBody = responseHandler('dailClicked field is Mantarory',false);    
                res.statusCode = 400;

                Integration_log__c logObj = new Integration_log__c();
                logObj.Integration_Type__c = 'IVR';
                logObj.Request_Payload__c = requestBody ;
                logObj.Response_Payload__c = res.responseBody != null ? res.responseBody.toString() : null;
                logObj.Status__c = 'Failed';
                insert logObj;

                return;
            }
            
            PhoneNumber = (String) requestMap.get('leadId');
            dailClicked = (String) requestMap.get('dailClicked');
>>>>>>> 2b8a56d (15th April 2026)
            System.debug('PhoneNumber==========> ' + PhoneNumber);
            List<Lead> leadList = [SELECT Id,Status,Phone,Name,Channel__c,PostalCode FROM Lead WHERE Phone=:PhoneNumber AND IsDeleted = false Order BY CreatedDate Desc LIMIT 1];
            system.debug('leadList =======>' +leadList);
            if(leadList.isEmpty()){
                res.responseBody = responseHandler('No Lead was found with the provided Id '+PhoneNumber,false);    
                res.statusCode = 400;
                
                Integration_log__c logObj = new Integration_log__c();
                logObj.Integration_Type__c = 'IVR';
                logObj.Request_Payload__c = requestBody ;
                logObj.Response_Payload__c = res.responseBody != null ? res.responseBody.toString() : null;
                logObj.Status__c = 'Failed';
                insert logObj;
                
                return;
            }
            l = leadList[0];
            System.debug('leadList[0]===>'+l);
            
            if((Boolean)requestMap.get('is_lost') == false){
                if(requestMap.containsKey('test_drive')){
                    Map<String,Object> testDriveDetails = (Map<String,Object>) requestMap.get('test_drive');
                    if(!testDriveDetails.containsKey('postal_Code')){
                        res.responseBody = responseHandler('postal_Code is mandatory',false);    
                        res.statusCode = 400;
                        return;
                    }
                    if(!testDriveDetails.containsKey('test_drive_date')){
                        res.responseBody = responseHandler('test_drive_date is mandatory',false);    
                        res.statusCode = 400;
                        return;
                    }
                    if(!testDriveDetails.containsKey('qualified_by')){
                        res.responseBody = responseHandler('qualified_by is mandatory',false);    
                        res.statusCode = 400;
                        return;
                    }
                    String qualifiedBy = (String)testDriveDetails.get('qualified_by');
                    System.debug('qualifiedBy===>'+qualifiedBy);
                    
                    List<Schema.PicklistEntry> picklistValuez = Lead.Channel__c.getDescribe().getPicklistValues();
                    for (Schema.PicklistEntry picklistValue : picklistValuez){
                        channelPicklistValues.add(picklistValue.getValue());
                    }   
                    
                    if(!channelPicklistValues.contains(qualifiedBy)){
                        res.responseBody = responseHandler('Bad Value for qualified_by, accepted values are '+channelPicklistValues,false);    
                        res.statusCode = 400;
                        return;
                    }
                    
                    String postal_Code = (String)testDriveDetails.get('postal_Code');
                    String test_drive_date = (String)testDriveDetails.get('test_drive_date');
                    
                    Datetime apiTime = Datetime.valueOfGmt(
                        test_drive_date.replace('T',' ').replace('Z','')
                    );
                    
                    Date localDate = apiTime.date();
                    //Datetime twoPM = Datetime.newInstance(localDate.year(),localDate.month(),localDate.day(),14, 0, 0);
                    Datetime twoPM = Datetime.newInstanceGmt(localDate.year(),localDate.month(),localDate.day(),14, 0, 0);
                    
                    if (apiTime <= twoPM) {
                        Test_Drive__c t = new Test_Drive__c();
                        
                        Datetime dt = Datetime.valueOf(test_drive_date.replace('T',' ').replace('Z','')).addHours(+1);
                        List<Pin_Code__c> listOfPincode = [Select Id,Dealer_Service_Center__c,Dealer_Service_Center__r.Center_Code__c from Pin_Code__c  where Area_Pincode__c =: l.PostalCode ];
                        if(listOfPincode.size() > 0){
                            List<User> userList = [Select Id from User where Contact.Account.Center_Code__c =: listOfPincode[0].Dealer_Service_Center__r.Center_Code__c AND IsActive = true];
                            if(userList.size()>0){
                                l.OwnerId =  userList[0].Id;    
                                update l;
                                
                                t.Name=l.Name;
                                t.Lead__c = l.Id;
                                t.Test_Ride_Date__c= dt;
                                t.Ride_Type__c='STR';
                                t.Test_Drive_Status__c='Scheduled';
                                insert t;
                                
                                l.Status='Test Ride';
                                l.PostalCode=postal_Code;
                                l.Channel__c=qualifiedBy;
                                l.IVR_Repsonse__c = Integer.valueOf(dailClicked);
                                update l;
                            }else{
                                t.Name=l.Name;
                                t.Lead__c = l.Id;
                                t.Test_Ride_Date__c= dt;
                                t.Ride_Type__c='STR';
                                t.Test_Drive_Status__c='New';
                                insert t;
                                
                                l.Status='Test Ride';
                                l.PostalCode=postal_Code;
                                l.Channel__c=qualifiedBy;
                                l.IVR_Repsonse__c = Integer.valueOf(dailClicked);
                                update l;
                            }
                        }
                        else{
                            t.Name=l.Name;
                            t.Lead__c = l.Id;
                            t.Test_Ride_Date__c= dt;
                            t.Ride_Type__c='STR';
                            t.Test_Drive_Status__c='New';
                            insert t;
                            
                            l.Status='Test Ride';
                            l.PostalCode=postal_Code;
                            l.Channel__c=qualifiedBy;
                            l.IVR_Repsonse__c = Integer.valueOf(dailClicked);
                            update l;
                        }
                        
                        
                        
                        System.debug('Updated Lead==>'+l);
                        System.debug('Updated Lead Channel===>'+l.Channel__c);
                        
                        res.responseBody = responseHandler('Test Drive got successfully created',true);
                        res.statusCode = 201;
                    } 
                    else {
                        Date tomorrow = Date.today().addDays(1);
                        Datetime tomorrowAt10AM = Datetime.newInstance(tomorrow.year(),tomorrow.month(),tomorrow.day(),10, 0, 0);
                        
                        Test_Drive__c t = new Test_Drive__c();
                        Datetime dt = Datetime.valueOf(test_drive_date.replace('T',' ').replace('Z','')).addHours(+1);
                        List<Pin_Code__c> listOfPincode = [Select Id,Dealer_Service_Center__c,Dealer_Service_Center__r.Center_Code__c from Pin_Code__c  where Area_Pincode__c =: l.PostalCode ];
                        if(listOfPincode.size() > 0){
                            
                            List<User> userList = [Select Id from User where Contact.Account.Center_Code__c =: listOfPincode[0].Dealer_Service_Center__r.Center_Code__c AND IsActive = true];
                            if(userList.size()>0){
                                l.OwnerId =  userList[0].Id;    
                                update l;
                                
                                t.Name=l.Name;
                                t.Lead__c = l.Id;
                                t.Test_Ride_Date__c= tomorrowAt10AM;
                                t.Ride_Type__c='STR';
                                t.Test_Drive_Status__c='Scheduled';
                                insert t;
                                
                                l.Status='Test Ride';
                                l.PostalCode=postal_Code;
                                l.Channel__c=qualifiedBy;
                                l.IVR_Repsonse__c = Integer.valueOf(dailClicked);
                                update l;
                            }else{
                                t.Name=l.Name;
                                t.Lead__c = l.Id;
                                t.Test_Ride_Date__c= tomorrowAt10AM;
                                t.Ride_Type__c='STR';
                                t.Test_Drive_Status__c='New';
                                insert t;
                                
                                l.Status='Test Ride';
                                l.PostalCode=postal_Code;
                                l.Channel__c=qualifiedBy;
                                l.IVR_Repsonse__c = Integer.valueOf(dailClicked);
                                update l;
                            }
                        }
                        else{
                            t.Name=l.Name;
                            t.Lead__c = l.Id;
                            t.Test_Ride_Date__c= tomorrowAt10AM;
                            t.Ride_Type__c='STR';
                            t.Test_Drive_Status__c='New';
                            insert t;
                            
                            l.Status='Test Ride';
                            l.PostalCode=postal_Code;
                            l.Channel__c=qualifiedBy;
                            l.IVR_Repsonse__c = Integer.valueOf(dailClicked);
                            update l;
                        }
                        
                        res.responseBody = responseHandler('Test Drive got successfully created',true);
                        res.statusCode = 201;
                    }
                }
                if(requestMap.containsKey('follow_up')){
                    Map<String,Object> followUpMap = (Map<String,Object>) requestMap.get('follow_up');
                    
                    String followup_date = (String) followUpMap.get('followup_date');
                    String followup_type = (String) followUpMap.get('followup_type');
                    String agent_id = (String) followUpMap.get('agent_id');
                    
                    if(followup_type == 'Agent' && String.isBlank(agent_id)){
                        res.responseBody = responseHandler('agent_id is mandatory',false);    
                        res.statusCode = 400;
                        return;
                    }
                    
                    Datetime dt = Datetime.valueOfGmt(followup_date.replace('T',' ').replace('Z',''));
                    
                    Follow_Up__c f = new Follow_Up__c();
                    f.Name = l.Name;
                    f.Lead__c = l.Id;
                    f.Follow_Up_Date__c = dt;
                    
                    if(followup_type == 'IVR'){
                        List<Group> queueName = [Select Id,Name,Type from Group where Type = 'Queue' AND Name = 'Head_Quarter'];
                        System.debug('queueName===>'+queueName);
                        f.OwnerId = queueName[0].Id;
                        //f.FollowUpType__c = 'IVR';
                        f.FollowUpType__c = 'Customer requested for follow-up';//changed by Aniket as per the sheet shared by Sachethana on 26th March 2026
                        insert f;
                        
                        System.debug('Folllllow Uup===>'+f);
                        System.debug('Follow Up Lead Id ===>'+f.Lead__c);
                        
                        system.debug('l =======>' +l);
                        l.Status='Follow Up';
                        l.OwnerId = queueName[0].Id;
                        l.IVR_Repsonse__c = Integer.valueOf(dailClicked);
                        update l;
                    }
                    /*else if(followup_type == 'Agent'){
                            List<User> userIdList = [SELECT Id,Ozonetel_Agent_Id__c FROM User WHERE Ozonetel_Agent_Id__c=:agent_id];
                            if(userIdList.isEmpty()){
                            res.responseBody = responseHandler('No User was found with the agent_id '+agent_id,true);
                            res.statusCode = 404;
                            return;
                            }
                            u=userIdList[0];
                            f.FollowUpType__c = 'Agent';
                            f.OwnerId=u.Id;
                            insert f;
                            
                            l.Status='Follow Up';
                            l.OwnerId = u.Id;
                            update l;
                        }*/
                    else if(followup_type == 'IVR Failed'){
                        List<Group> queueName = [Select Id,Name from Group where Type = 'Queue' AND Name = 'Head_Quarter'];
                        f.OwnerId = queueName[0].Id;
                        f.FollowUpType__c = 'IVR Failed';
                        insert f;
                        
                        l.Status='Follow Up';
                        l.OwnerId = queueName[0].Id;
                        l.IVR_Repsonse__c = Integer.valueOf(dailClicked);
                        update l;
                        
                        System.enqueueJob(new IVRFailedWhatsAppQueueable(new List<Id>{l.Id}));
                    }
                    else if(followup_type == 'CNC'){
                        List<User> userIdList = [SELECT Id,Ozonetel_Agent_Id__c FROM User WHERE Ozonetel_Agent_Id__c=:agent_id];
                        if(userIdList.isEmpty()){
                            res.responseBody = responseHandler('No User was found with the agent_id '+agent_id,true);
                            res.statusCode = 404;
                            return;
                        }
                        u=userIdList[0];
                        //f.FollowUpType__c = 'Agent';
                        f.FollowUpType__c = 'Customer Not Connected With Agent';//changed by Aniket as per the sheet shared by Sachethana on 26th March 2026
                        f.OwnerId=u.Id;
                        insert f;
                        
                        System.debug('Second Time Queueable Was called===>');
                        System.enqueueJob(new OzonetelLeadCreationQueueable(new List<Id>{l.Id},true));//added by Aniket on 27th March As per new Requirement 
                        
                        l.Status='Follow Up';
                        l.OwnerId = u.Id;
                        l.IVR_Repsonse__c = Integer.valueOf(dailClicked);
                        update l;
                        
                    }
                    res.responseBody = responseHandler('Follow Up got successfully created',true);
                    res.statusCode = 201;
                }
            }
            else{
                l.Status= 'Close Lost';
                l.Lost_Reason__c = 'Lost in IVR';
                l.IVR_Repsonse__c = Integer.valueOf(dailClicked);
                update l;
                
                res.responseBody = responseHandler('Lead Has been Marked Lost',true);
                res.statusCode = 201;
            }
        }
        catch(Exception e){
            System.debug('Error Occured===>'+e.getMessage());
            System.debug('Error Line Number Is====>'+e.getLineNumber());
            res.responseBody = responseHandler(e.getMessage(),true);
            res.statusCode = 500;
        }
    }
    
    private static Blob responseHandler(String message,Boolean successOrFail){
        try{
            Map<String,Object> responsePayload = new Map<String,Object>();
            Map<String,Object> data = new Map<String,Object>();
            data.put('message',message);
            data.put('success',successOrFail);
            responsePayload.put('data',data);
            return Blob.valueof(JSON.serializePretty(responsePayload));
        }
        catch(Exception e){
            return null;
        }
    }
    
}