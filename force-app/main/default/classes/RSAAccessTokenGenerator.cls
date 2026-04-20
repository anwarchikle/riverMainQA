/**
 * @description       : 
 * @author            : Aniket Karmakar
 * @group             : 
 * @last modified on  : 04-14-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public without sharing class RSAAccessTokenGenerator {

    public static String generateAccessAndRefreshToken(String tokenMethod,RSA_Token_Manager__c rsaToken){

        RSA_Client_Creds__c r = RSA_Client_Creds__c.getInstance('RSA Creds');

        String base_url = r.Base_URL__c;
        String client_id = r.Client_Id__c;
        String client_secret = r.Client_Secret__c;
        String key_id = r.Key_Id__c;

        try{

            /*RSA_Token_Manager__c rsaToken = [SELECT Id, Access_Token__c, Refresh_Token__c,Last_Access_Token_Generation_Time__c,Last_Refresh_Token_Generation_Time__c FROM RSA_Token_Manager__c LIMIT 1];*/

            if(tokenMethod == 'generateBothAccessAndRefreshToken'){

                Map<String,Object> payload = new Map<String,Object>();

                payload.put('clientSecretCode',client_secret);
                payload.put('clientId',client_id);


                HttpResponse res = sendRequest(base_url + '/api/order/client/tieup/login',key_id,payload);

                return handleFullTokenResponse(res, rsaToken);

            } else {

                Map<String,Object> payload = new Map<String,Object>();
                payload.put('refreshToken',rsaToken.Refresh_Token__c);
                payload.put('clientId',client_id);


                HttpResponse res = sendRequest(base_url + '/api/order/client/tieup/refresh-token', key_id,payload);

                return handleAccessTokenResponse(res, rsaToken);
            }

        }catch(Exception e){
            System.debug('Error ===> ' + e.getMessage() + ' Line: ' + e.getLineNumber());
            return e.getMessage();
        }
    }

    
    private static HttpResponse sendRequest(String endpoint, String keyId, Map<String,Object> payload){

        Http http = new Http();
        HttpRequest req = new HttpRequest();

        req.setEndpoint(endpoint);
        req.setMethod('POST');
        req.setHeader('Content-Type','application/json');
        req.setHeader('key-id',keyId);
        req.setBody(JSON.serialize(payload));

        System.debug('Payload ===========>'+JSON.serializePretty(payload));

        return http.send(req);
    }

    
    private static String handleFullTokenResponse(HttpResponse res, RSA_Token_Manager__c rsa){

        if(res.getStatusCode() != 200 && res.getStatusCode() != 201){
            return 'error';
        }

        Map<String,Object> responseMap = (Map<String,Object>) JSON.deserializeUntyped(res.getBody());

        if(!(Boolean)responseMap.get('status')){
            return 'error';
        }

        Map<String,Object> data = (Map<String,Object>) responseMap.get('data');

        rsa.Access_Token__c = (String)data.get('token');
        rsa.Refresh_Token__c = (String)data.get('refreshToken');
        rsa.Last_Access_Token_Generation_Time__c = System.now();
        rsa.Last_Refresh_Token_Generation_Time__c = System.now();

        
        //updateTokenRecord(rsa);
        //update rsa;

        return rsa.Access_Token__c;
    }

    
    private static String handleAccessTokenResponse(HttpResponse res, RSA_Token_Manager__c rsa){

        if(res.getStatusCode() != 200 && res.getStatusCode() != 201){
            return 'error';
        }

        Map<String,Object> responseMap = (Map<String,Object>) JSON.deserializeUntyped(res.getBody());

        if(!(Boolean)responseMap.get('status')){
            return 'error';
        }

        Map<String,Object> data = (Map<String,Object>) responseMap.get('data');

        rsa.Access_Token__c = (String)data.get('token');
        rsa.Last_Access_Token_Generation_Time__c = System.now();
      
        //updateTokenRecord(rsa);
        //update rsa;

        return rsa.Access_Token__c;
    }
    
    private static void updateTokenRecord(RSA_Token_Manager__c rsa){
          System.debug('RSA==>'+rsa);
        try{
            update rsa;
            System.debug('Updated Record of RSA Object===>'+rsa);
            
        }catch(Exception e){
            System.debug('Error occured==>'+e.getMessage() + ' at line number ==>'+e.getLineNumber());
        }
    }
}