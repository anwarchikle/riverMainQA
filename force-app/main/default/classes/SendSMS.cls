public class SendSMS {
    @future(callout=true)
    public static void sendSMS(String phoneNumber,String instanceName,String dateValue,String location,String customerName) {
 
        System.debug('sendSMS Method Started');
 
        SMS_Integration__c config =
            SMS_Integration__c.getInstance(instanceName);
 
        System.debug('Config :: ' + config);
        String body_for_request = config.Body__c;
        String template_id = config.Template_id__c;
        if(!phoneNumber.contains('+91')){
            phoneNumber = '+91'+ phoneNumber;
        }
        System.debug('phoneNumber===>'+phoneNumber);   
        
        //Case Creation
        if(template_id == '1207169658462274528'){
            body_for_request = body_for_request.replace('{#var#}',customerName);
        }
		
		//Test Ride Created        
        if(template_id == '1207177858406725125'){
            body_for_request = body_for_request.replace('{#date#}',dateValue);
            body_for_request = body_for_request.replace('{#location#}',location);
        }
        
        //Test ride type changes to HTR
        if(template_id == '1207177858991114048'){
            body_for_request = body_for_request.replace('{#date#}',dateValue);
            body_for_request = body_for_request.replace('{#location#}',location);
        }
 
        HttpRequest req = new HttpRequest();
 
        req.setEndpoint(config.End_Point__c);
        req.setMethod('POST');
 
        req.setHeader('Content-Type', 'application/json');
        req.setHeader('api-key', config.Api_Key__c);
 
        Map<String,Object> requestBody = new Map<String,Object>();
 
        requestBody.put('to', phoneNumber);
        requestBody.put('type', config.Type__c);
        requestBody.put('sender', config.Sender__c);
        requestBody.put('channel', config.Channel__c);
        requestBody.put('body', body_for_request);
 
        if(String.isNotBlank(config.Template_id__c)){
 
            requestBody.put(
                'template_id',
                config.Template_id__c
            );
        }
 
        String jsonBody = JSON.serialize(requestBody);
        System.debug('Request Body :: ' + JSON.serializePretty(requestBody));
        req.setBody(jsonBody);
 
        Http http = new Http();
        HttpResponse res = http.send(req);
 
        System.debug('Response Status Code :: ' + res.getStatusCode());
        System.debug('Response Body :: ' + res.getBody());
 
        if(res.getStatusCode() == 200 || res.getStatusCode() == 201 || res.getStatusCode() == 202){
            System.debug('SMS Was sent successfully');
        }
    }
}