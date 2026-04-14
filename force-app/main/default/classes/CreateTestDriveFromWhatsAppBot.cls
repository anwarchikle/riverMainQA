@RestResource(urlMapping='/create_test_drive')
global class CreateTestDriveFromWhatsAppBot {
    @HttpPost
    global static void createTestDrive(){
        
        RestRequest req = RestContext.request;  
        RestResponse res = RestContext.response; 
        
        String requestBody = req.requestBody.toString();  
        Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(requestBody);  
        
        Set<String> channelPicklistValues = new Set<String>();
        
        System.debug('Request Body from Ozonetel ===>'+requestMap);
        
        Lead l;
        String leadId;
        
        try{
            
            if(!requestMap.containsKey('phone')){
                
                res.responseBody = responseHandler('Phone Number is Mantarory',false);    
                res.statusCode = 400;
                return;
            }
            
            leadId = (String) requestMap.get('phone');
            List<Lead> leadList = [SELECT Id,Status,Phone,Name,Channel__c,IsConverted FROM Lead WHERE Phone=:leadId AND Status != 'Closed lost' AND IsConverted = false ORDER BY CreatedDate DESC LIMIT 1];
            if(leadList.isEmpty()){
                res.responseBody = responseHandler('No Lead was found with the provided Phone Number '+leadId,false);    
                res.statusCode = 400;
                return;
            }
            l = leadList[0];
            
            
            
            if(requestMap.containsKey('test_drive')){
                
                Map<String,Object> testDriveDetails = (Map<String,Object>) requestMap.get('test_drive');
                
                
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
                
                system.debug('testDriveDetails ====>' + testDriveDetails);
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
                    
                    t.Name=l.Name;
                    t.Lead__c = l.Id;
                    t.Test_Ride_Date__c= dt;
                    t.Ride_Type__c='STR';
                    t.Test_Drive_Status__c='Scheduled';
                    insert t;
                    
                    l.Status='Test Ride';
                    l.Channel__c=qualifiedBy;
                    update l;
                    
                    System.debug('Updated Lead==>'+l);
                    System.debug('Updated Lead Channel===>'+l.Channel__c);
                    
                    res.responseBody = responseHandler('Test Drive got successfully created',true);
                    res.statusCode = 201;
                } 
                else {
                    Date tomorrow = Date.today().addDays(1);
                    Datetime tomorrowAt10AM = Datetime.newInstance(tomorrow.year(),tomorrow.month(),tomorrow.day(),10, 0, 0);
                    
                    Test_Drive__c t = new Test_Drive__c();
                    t.Name=l.Name;
                    t.Lead__c = l.Id;
                    t.Test_Ride_Date__c= tomorrowAt10AM;
                    t.Ride_Type__c='STR';
                    t.Test_Drive_Status__c='Scheduled';
                    insert t;
                    
                    l.Status='Test Ride';
                    l.Channel__c=qualifiedBy;
                    update l;
                    
                    res.responseBody = responseHandler('Test Drive got successfully created',true);
                    res.statusCode = 201;
                }
            }
            
            
        }catch(Exception e){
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