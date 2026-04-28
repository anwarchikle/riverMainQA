@RestResource(urlMapping='/update_status/*')
global without sharing class MessageUpdateAPI {
    @HttpPost
    global static void updateMessageStatus(){

        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        Message_Manager__c m;
        String message_id;
        Map<String,Object> reqMap = new Map<String,Object>();
        Map<String,Object> responseMap = new Map<String,Object>();
        String statusValue;

        try{
            String reqBody = req.requestBody != null ? req.requestBody.toString() : '';
            message_id = req.requestURI.subString(req.requestURI.lastIndexOf('/')+1);

            if(!String.isBlank(reqBody)){
                reqMap = (Map<String,Object>) JSON.deserializeUntyped(reqBody);
            }

            if(String.isBlank(message_id)){
                res.statusCode=400;
                responseMap.put('success', false);
                responseMap.put('message', 'id is not provided in the url');
                statusValue = 'Failed';
                insertLog(reqMap,responseMap,statusValue);
                res.responseBody = responseMethod(false,message_id,'id is not provided in the url');
                return;
            }

            List<Message_Manager__c> msgList = [SELECT Id,Message_Id__c,Message_Status__c FROM Message_Manager__c WHERE Message_Id__c =:message_id LIMIT 1];

            if(msgList.isEmpty()){
                res.statusCode=400;
                responseMap.put('success', false);
                responseMap.put('message', 'no conversation found with id '+message_id);
                statusValue = 'Failed';
                insertLog(reqMap,responseMap,statusValue);
                res.responseBody = responseMethod(false,message_id,'no conversation found with id '+message_id);
                return;
            }

            m = msgList[0];

            if(!reqMap.containsKey('type')){
                res.statusCode=400;
                responseMap.put('success', false);
                responseMap.put('message', 'type is mandatory');
                statusValue = 'Failed';
                insertLog(reqMap,responseMap,statusValue);
                res.responseBody = responseMethod(false,message_id,'type is mandatory');
                return;
            }

            List<String> typeValues = new List<String>{'w','s'};
            String type = (String)reqMap.get('type');

            if(!typeValues.contains(type)){
                res.statusCode=400;
                responseMap.put('success', false);
                responseMap.put('message', 'Bad Value for type. Accepted values are '+typeValues);
                statusValue = 'Failed';
                insertLog(reqMap,responseMap,statusValue);
                res.responseBody = responseMethod(false,message_id,'Bad Value for type. Accepted values are '+typeValues);
                return;
            }

            if(!reqMap.containsKey('status')){
                res.statusCode=400;
                responseMap.put('success', false);
                responseMap.put('message', 'status is mandatory');
                statusValue = 'Failed';
                insertLog(reqMap,responseMap,statusValue);
                res.responseBody = responseMethod(false,message_id,'status is mandatory');
                return;
            }

            String status = (String)reqMap.get('status');

            m.Message_Status__c = status;
            m.Message_Type__c = type == 'w' ? 'WhatsApp' : 'SMS';
            update m;

            res.statusCode=200;
            responseMap.put('success', true);
            responseMap.put('message', 'Status is updated successfully');
            statusValue = 'Success';
            insertLog(reqMap,responseMap,statusValue);
            res.responseBody = responseMethod(true,message_id,'Status is updated successfully');

        }catch(Exception e){
            responseMap.put('success', false);
            responseMap.put('message', e.getMessage());
            statusValue = 'Failed';
            insertLog(reqMap,responseMap,statusValue);
        }
    }

    private static void insertLog(Map<String,Object> requestMap, Map<String,Object> responseMap, String status){
        insert new Integration_Log__c(
            Integration_Type__c = 'WhatsApp Status',
            Request_Payload__c = JSON.serializePretty(requestMap),
            Responses__c = JSON.serializePretty(responseMap),
            Response_Payload__c = JSON.serializePretty(responseMap),
            Status__c = status
        );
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

            return Blob.valueof(JSON.serializePretty(payload));

        }catch(Exception e){
            return null;
        }
    }
}