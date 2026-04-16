/**
* @description       : 
* @author            : ChangeMeIn@UserSettingsUnder.SFDoc
* @group             : 
* @last modified on  : 04-03-2026
* @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
global without sharing class BulkFollowUpInOzonetel implements Database.Batchable<sObject>, Schedulable,Database.allowsCallouts{
    global Database.QueryLocator start(Database.BatchableContext bc) {
        String query = 'SELECT Id, Follow_Up_Date__c, Lead__r.Phone, FollowUpType__c ' +
            'FROM Follow_Up__c ' +
<<<<<<< HEAD
            'WHERE Follow_Up_Date__c = TODAY ' +
=======
            'WHERE Follow_Up_Date__c = YESTERDAY ' +
>>>>>>> 2b8a56d (15th April 2026)
            'AND FollowUpType__c = \'IVR Failed\'';
        
        System.debug('FollowUp List===>'+Database.query(query));
        
        return Database.getQueryLocator(query);
        
    }
    
    global void execute(Database.BatchableContext bc, List<Follow_Up__c> scope) {
        
        
        
        List<Ozonetel_Lead_Creation_Details__c> details = Ozonetel_Lead_Creation_Details__c.getAll().values();
        Ozonetel_Lead_Creation_Details__c r = Ozonetel_Lead_Creation_Details__c.getInstance('Ozonetel Details');
        
        
        Map<String, Object> bulkMap = new Map<String, Object>();
        bulkMap.put('map', new List<String>{ 'PhoneNumber' });
        List<List<String>> dataList = new List<List<String>>();
        
        for(Follow_Up__c f : scope){
            dataList.add(new List<String>{f.Lead__r.Phone});
        }
        bulkMap.put('data', dataList);
        
        String bulkData = JSON.serialize(bulkMap);
        System.debug('bulkData===>'+JSON.serializePretty(bulkMap));
        
        
        String boundary = '----WebKitFormBoundary7MA4YWxkTrZu0gW';
        
        
        String body = '';
        
        body += addField(boundary, 'campaignName', r.Campaign_Name__c);
        body += addField(boundary, 'apiKey', 'KK47b958dee3505cf2e2c6391c27bbaba4');
        body += addField(boundary, 'bulkData', bulkData);
        body += addField(boundary, 'userName', 'river_mobility');
        body += addField(boundary, 'action', 'start');
        body += addField(boundary, 'checkDuplicate', 'true');
        
        body += '--' + boundary + '--';
        
        
        HttpRequest req = new HttpRequest();
        req.setEndpoint(r.Base_URL__c+'/cloudAgentRestAPI/index.php/AddCampaignBulkDataV4/addBulkData/format/json%27');
        req.setMethod('POST');
        
        req.setHeader('accept', 'application/json');
        req.setHeader('Content-Type', 'multipart/form-data; boundary=' + boundary);
        
        req.setBody(body);
        
        System.debug('Body===>'+body);
        
        Http http = new Http();
        
        HttpResponse res = http.send(req);
        System.debug('Status: ' + res.getStatus());
        System.debug('Response: ' + res.getBody());
        
        System.debug('Body===>' + res.getBody());
        if(res.getStatusCode() == 200 || res.getStatusCode() == 201){
            
            Map<String,Object> responseMap = (Map<String,Object>) JSON.deserializeUntyped(res.getBody());
            if(responseMap.containsKey('status')){
                String status = (String) responseMap.get('status');
                String message = (String) responseMap.get('message');
                if(status == 'Success'){
                    System.debug('Message==>' + message);
                }else{
                    Integration_log__c logObj = new Integration_log__c();
                    logObj.Integration_Type__c = 'IVR';
                    logObj.Request_Payload__c = req.getBody();
                    logObj.Response_Payload__c = res.getBody();
                    logObj.Status__c = 'Failed';
                    insert logObj;
                }
            }
        }else{
            Integration_log__c logObj = new Integration_log__c();
            logObj.Integration_Type__c = 'IVR';
            logObj.Request_Payload__c = req.getBody();
            logObj.Response_Payload__c = res.getBody();
            logObj.Status__c = 'Failed';
            insert logObj;
        }
        
    }
    global static String addField(String boundary, String name, String value) {
        String part = '--' + boundary + '\r\n';
        part += 'Content-Disposition: form-data; name="' + name + '"\r\n\r\n';
        part += value + '\r\n';
        return part;
    }                     
    
    
    global void finish(Database.BatchableContext bc) {
        System.debug('Bulk Upload Leads in Ozonetel finished');
    }
    
    global void execute(SchedulableContext sc) {
        Database.executeBatch(new BulkFollowUpInOzonetel(), 50);
    }
}