/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : resubmitRSASubscriptionController
 * Author          : <YourName>
 * Created Date    : Apr 17, 2026
 * Last Modified By: <YourName>
 * Last Modified On: Apr 17, 2026
 * Description     : This class implements for......
 *  
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  Apr 17, 2026  │ <YourName>   │ Initial version
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */

public without sharing class resubmitRSASubscriptionController {

	@AuraEnabled
	public static rsaWrapper getCurrentOrderReference(String orderId) {
		   System.debug('resubmitRSASubscriptionController is being called');
		   System.debug('orderId===>'+orderId);

		try{
			 User u;
		     Order o;

			Id currentUserId = UserInfo.getUserId();
			System.debug('currentUserId===>'+currentUserId);
			List<User> userList = [SELECT Id,ProfileId,Profile.Name FROM User WHERE Id=:currentUserId LIMIT 1];
			if(!userList.isEmpty()){
				u = userList[0];
			}
			System.debug('User===>'+u);
			List<Order> orderList = [SELECT Id,RSA_Subscription_Creation_Status__c,RecordType.Name FROM Order WHERE Id =:orderId LIMIT 1];
			System.debug('orderList===>'+orderList);
			if(!orderList.isEmpty()){
				o = orderList[0];
			}
			System.debug('Order===>'+o);
			rsaWrapper r = new rsaWrapper();
			if (o != null) {
			r.orderRsaStatus = o.RSA_Subscription_Creation_Status__c;
			r.orderId = o.Id;
			r.orderRecordTypeName = o.RecordType.Name;
			}

			if (u != null) {
			r.currentProfileName = u.Profile.Name;
			}

			return r;

		}catch(Exception e){
			System.debug('Error Occured ===> '+e.getMessage() + ' at Line Number ===>'+e.getLineNumber());
			return new rsaWrapper();
		}
	}
	public class rsaWrapper{
		@AuraEnabled
		Public String orderRsaStatus{get;set;}
		@AuraEnabled
		Public String currentProfileName{get;set;}
		@AuraEnabled
		Public String orderId{get;set;}
		@AuraEnabled
		Public String orderRecordTypeName{get;set;}


	}

	@AuraEnabled
	public static String createSubscriptionFromLWC(String orderId){
		Order o;
		try{
			List<Order> enrichedOrders = [SELECT Id,Account.Name, Account.Phone,Assigned_Vehicle__r.VehicleIdentificationNumber,Assigned_Vehicle__r.RSA_Activation__c,Assigned_Vehicle__r.VehicleRegistrationNumber,RSA_Subscription_Creation_Status__c,OrderNumber,Status,RecordType.Name,RSA_Failure_Date__c,Account.RSA_Seller_Id__c,Dealer__r.Service_Center__r.Dealer_Ref_No_For_RSA__c FROM Order WHERE Id =:orderId];
			if(enrichedOrders.isEmpty()) return 'Order is not found';

			o = enrichedOrders[0];
           
		    String isSuccessOrFail = createSubscription(o);

			if(isSuccessOrFail == 'Subscription got created'){
               return 'SUCCESS';
			}
			return 'FAILED';

			
			



		}catch(Exception e){
			System.debug('Error Occured===>'+e.getMessage() + ' at Line Number===>'+e.getLineNumber());
			return String.valueOf(e.getMessage());
		}
	}


	public static String createSubscription(Order o){
            System.debug('createSubscription is being invoked');
            RSA_Client_Creds__c r = RSA_Client_Creds__c.getInstance('RSA Creds');

            String base_url = r.Base_URL__c;
            String client_id = r.Client_Id__c;
            String client_secret = r.Client_Secret__c;
            String key_id = r.Key_Id__c;

			RSA_Token_Manager__c tokenRec = [
                 SELECT Id, Access_Token__c, Refresh_Token__c,
                 Last_Access_Token_Generation_Time__c,
                 Last_Refresh_Token_Generation_Time__c
                 FROM RSA_Token_Manager__c LIMIT 1
             ];

            String token = RSATokenManager.generateToken(tokenRec);
            System.debug('Token===>'+token);
    try{
        Http http = new Http();
        HttpRequest req = new HttpRequest();

        Map<String,Object> payload = new Map<String,Object>();
        payload.put('purchaseThrough',System.Label.RSApurchaseThrough);
        payload.put('planId',getPlanList(token));
        //payload.put('sellerId',Integer.valueof(System.Label.RSAsellerId));
        payload.put('sellerId',0);
        payload.put('dealerRefNo',String.valueof(o.Dealer__r.Service_Center__r.Dealer_Ref_No_For_RSA__c));
        payload.put('vehicleRegNo',String.valueof(o.Assigned_Vehicle__r.VehicleRegistrationNumber));
        payload.put('vehicleChassisNo',String.valueof(o.Assigned_Vehicle__r.VehicleIdentificationNumber));
        payload.put('vehicle','River-Indie');//HardCoded For Now
        payload.put('customerMobileNo',String.valueof(o.Account.Phone));
        payload.put('customerName',String.valueof(o.Account.Name));
        payload.put('clientId',client_id);

        String body = JSON.serializePretty(payload);

        System.debug('Body for Creating Subscription ===>'+body);

        req.setBody(body);
        req.setMethod('POST');
        req.setHeader('key-id',key_id);
        req.setHeader('Content-Type','application/json');
        req.setHeader('Authorization','Bearer '+token);
        req.setEndpoint(base_url+'/api/order/client/tieup/subscription-creation-new');

        HttpResponse res = http.send(req);

        if(res.getStatusCode() == 200 || res.getStatusCode() == 201){
            Map<String,Object> responseMap = (Map<String,Object>) JSON.deserializeUntyped(res.getBody());
            if(responseMap.containsKey('data')){
                Map<String,Object> dataMap = (Map<String,Object>) responseMap.get('data');

                List<Vehicle> vehicleList = [SELECT Id,RSA_Start_Date__c,RSA_End_Date__c,RSA_Subscription_ID__c,RSA_Activation__c,VehicleIdentificationNumber FROM Vehicle WHERE VehicleIdentificationNumber =:o.Assigned_Vehicle__r.VehicleIdentificationNumber LIMIT 1];
                if(vehicleList.isEmpty()) return 'Vehicle was not found';

                Vehicle v = vehicleList[0];
                v.RSA_Activation__c = true;
                v.RSA_Start_Date__c = dataMap.containsKey('startDate') ? (String)dataMap.get('startDate') : 'Not Available';
                v.RSA_End_Date__c = dataMap.containsKey('expiryDate') ? (String)dataMap.get('expiryDate') : 'Not Available';
                v.RSA_Subscription_ID__c = dataMap.containsKey('subscriptionId') ? (Integer)dataMap.get('subscriptionId') : null;
                v.RSA_Certificate__c = dataMap.containsKey('certificateUrl') ? (String)dataMap.get('certificateUrl') : 'No PDF Found';
                update v;

				o.RSA_Subscription_Creation_Status__c = 'Success';
				update o;
                
				if(tokenRec != null){
                    update tokenRec;
                }
                
                insertLogs(body,res.getBody(),'',o.Id,true);
                System.debug('Certificate===>'+dataMap.get('certificateUrl'));
				return 'Subscription got created';
            }
        }else{
            System.debug('Error Body ====> '+res.getBody());

            Map<String,Object> responseMap = (Map<String,Object>) JSON.deserializeUntyped(res.getBody());
            String error_msg = responseMap.containsKey('message') ? (String)responseMap.get('message') : 'Error From Ready Assist'; 
            //List<Order> ordList = [SELECT Id,RSA_Subscription_Creation_Status__c,RecordType.Name,OrderNumber,Status FROM Order WHERE Id=:currentOrderId LIMIT 1];
            //Order order = ordList[0];
            if(o.RecordType.Name == 'OTC'){
                sendFailureEmail(o,error_msg);
                o.Status = 'Pre Invoice';
                o.RSA_Subscription_Creation_Status__c = 'Failed';
                o.RSA_Failure_Date__c = System.now();
                update o;
            }else if(o.RecordType.Name == 'Vehicle'){
                sendFailureEmail(o,error_msg);
                o.RSA_Subscription_Creation_Status__c = 'Failed';
                o.RSA_Failure_Date__c = System.now();
                update o;
            }

            if(tokenRec != null){
                update tokenRec;
            }
            insertLogs(body,res.getBody(),error_msg,o.Id,false);
			return String.valueOf(res.getBody());
        }

		return 'Process going on';


        

    }catch(Exception e){
        System.debug('Error Occured==>'+e.getMessage() + ' at line number ===>'+e.getLineNumber());
		return String.valueOf(e.getMessage());
    }
 }


 public static Integer getPlanList(String token){
            RSA_Client_Creds__c r = RSA_Client_Creds__c.getInstance('RSA Creds');

            String base_url = r.Base_URL__c;
            String client_id = r.Client_Id__c;
            String client_secret = r.Client_Secret__c;
            String key_id = r.Key_Id__c;

        try{


            Http http = new Http();
            HttpRequest req = new HttpRequest();
            req.setEndpoint(base_url+'/api/order/client/tieup/tagged/subscription-plans?clientId='+client_id);
            req.setMethod('GET');
            req.setHeader('Content-Type','application/json');
            req.setHeader('key-id',key_id);
            req.setHeader('Authorization','Bearer '+token);

            HttpResponse res = http.send(req);
            if(res.getStatusCode() == 200 || res.getStatusCode() == 201){
                Map<String,Object> responseMap = (Map<String,Object>) JSON.deserializeUntyped(res.getBody());
                if(responseMap.containsKey('data')){
                    List<Object> dataList = (List<Object>) responseMap.get('data');
                    Integer planId;
                    if(!dataList.isEmpty()){
                        Map<String, Object> firstDataItem = (Map<String, Object>) dataList[0];
                        planId = (Integer) firstDataItem.get('planId');
                        System.debug('planId===>'+planId);
                        return planId;
                    }
                }
            }
            return null;


        }catch(Exception e){
            System.debug('Error Occured===>'+e.getMessage() + ' at Line Number===>'+e.getLineNumber());
            return null;
        }
}

 public static void sendFailureEmail(Order ord, String errorBody){
    try{
        User u = [SELECT Id, Name, Email FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];

        String subject = 'RSA Subscription Failed - ' + ord.OrderNumber;

        String htmlBody = 
        '<html>' +
            '<body style="font-family: Arial, sans-serif; background-color:#f4f6f9; padding:20px;">' +

                '<div style="max-width:600px; margin:auto; background:white; padding:20px; border-radius:8px; box-shadow:0 2px 6px rgba(0,0,0,0.1);">' +

                    '<h2 style="color:#d32f2f; margin-bottom:10px;">⚠ RSA Subscription Failed</h2>' +

                    '<p style="font-size:14px; color:#333;">The system was unable to create an RSA subscription for the following order:</p>' +

                    '<table style="width:100%; border-collapse:collapse; margin-top:15px;">' +
                        '<tr>' +
                            '<td style="padding:10px; border:1px solid #ddd; font-weight:bold; background:#fafafa;">Order Number</td>' +
                            '<td style="padding:10px; border:1px solid #ddd;">' + ord.OrderNumber + '</td>' +
                        '</tr>' +
                        '<tr>' +
                            '<td style="padding:10px; border:1px solid #ddd; font-weight:bold; background:#fafafa;">Error</td>' +
                            '<td style="padding:10px; border:1px solid #ddd; color:#d32f2f;">' + errorBody + '</td>' +
                        '</tr>' +
                    '</table>' +

                    '<p style="margin-top:20px; font-size:13px; color:#555;">' +
                        'Please try again manually or wait for the system retry.' +
                    '</p>' +

                '</div>' +

            '</body>' +
        '</html>';

        List<OrgWideEmailAddress> oweaList = [SELECT Id FROM OrgWideEmailAddress WHERE Address = 'support@rideriver.com' LIMIT 1];
        System.debug('OrgWideEmailAddress List In Salesforce==>'+oweaList);
        
        List<String> errorMessageReceivers = System.Label.RSA_Email_Recepients.split(',');
        List<String> toAddresses = new List<String>();
        toAddresses.add(u.Email);
        toAddresses.addAll(errorMessageReceivers);

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(toAddresses);
        mail.setSubject(subject);
        mail.setHtmlBody(htmlBody);
        mail.setOrgWideEmailAddressId(oweaList[0].Id);

        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{mail});

    }catch(Exception e){
        System.debug('Email Error: ' + e.getMessage());
    }
}
public static void insertLogs(String reqBody,String resBody,String error,Id orderId,Boolean successOrfail){
    try{
        Integration_Log__c logObj = new Integration_Log__c(
            Integration_Type__c = 'RSA',
            Request_Payload__c = reqBody,
            Response_Payload__c = resBody,
            Error_Message__c = error,
            Status__c = successOrfail == true ? 'Success' : 'Failed',
            Order__c=orderId
        );
        insert logObj;

    }catch(Exception e){
        System.debug('Error Occurred ===>'+e.getMessage()+' at Line Number==>'+e.getLineNumber());
    }
}

}