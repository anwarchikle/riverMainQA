/**
 * @description       : 
 * @author            : Md Anwar Chikle
 * @group             : 
 * @last modified on  : 04-22-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
@RestResource(urlMapping='/update_status/*')
global without sharing class MessageUpdateAPI {
    @HttpPost
    global static void updateMessageStatus(){

        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        Message_Manager__c m;
        String message_id;

        try{
            String reqBody = req.requestBody != null ? req.requestBody.toString() : '';
             message_id = req.requestURI.subString(req.requestURI.lastIndexOf('/')+1);
             System.debug('message_id===>'+message_id);
             if(message_id == null || message_id == ''){
                res.statusCode=400;
                res.responseBody = responseMethod(false,message_id,'id is not provided in the url');
                return;
             }
             List<Message_Manager__c> msgList = [SELECT Id,Message_Id__c,Message_Status__c FROM Message_Manager__c WHERE Message_Id__c =:message_id LIMIT 1];
             if(msgList.isEmpty()){
                res.statusCode=400;
                res.responseBody = responseMethod(false,message_id,'no conversation found with id '+message_id);
                return;
             }
             m = msgList[0];

             Map<String,Object> reqMap = (Map<String,Object>) JSON.deserializeUntyped(reqBody);
             
             if(!reqMap.containsKey('type')){
                res.statusCode=400;
                res.responseBody = responseMethod(false,message_id,'type is mandatory');
                return;
             }
             List<String> typeValues = new List<String>{'w','s'};
             String type = reqMap.containsKey('type') ? (String)reqMap.get('type') : 'Not Found';
             if(!typeValues.contains(type)){
                res.statusCode=400;
                res.responseBody = responseMethod(false,message_id,'Bad Value for type. Accepted values are  '+typeValues);
                return;
             }
             if(!reqMap.containsKey('status')){
                res.statusCode=400;
                res.responseBody = responseMethod(false,message_id,'status is mandatory');
                return;
             }
             String status = (String)reqMap.get('status');
             m.Message_Status__c = status;
             m.Message_Type__c = type == 'w' ? 'WhatsApp' : 'SMS';
             update m;

            res.statusCode=200;
            res.responseBody = responseMethod(true,message_id,'Status is updated successfully');


        }catch(Exception e){

        }
    }
    private static Blob responseMethod(Boolean successOrFailure,String message_id,String message){
        try{
            Map<String,Object> payload = new Map<String,Object>();
            Map<String,Object> data = new Map<String,Object>();
            data.put('message',message);

            if(String.isNotBlank(message_id)){
               data.put('id',message_id);
            }
            
            payload.put('data',data);
            payload.put('success',successOrFailure);

            Blob responseBody = Blob.valueof(JSON.serializePretty(payload));

            System.debug('responseBody====>'+JSON.serializePretty(payload));

            return responseBody;

        }catch(Exception e){
            System.debug('Error Occured===>'+e.getMessage() + ' at Line Number==>'+e.getLineNumber());
            return null;
        }
    }
}