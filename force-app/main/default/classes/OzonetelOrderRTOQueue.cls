/**
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 * Class Name      : SendWhatsAppOnRTOQueueable
 * Author          : Md Anwar Chikle
 * Created Date    : May 6, 2026
 * Last Modified By: Md Anwar Chikle
 * Last Modified On: May 6, 2026
 * Description     : This class implements for to send whatsaap message on RTO Registration
 *  
 * Change History  :
 *  Date          │   Author     │   Change
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 *  May 6, 2026  │ Md Anwar Chikle   │ Initial version
 * ――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――――
 */

public class OzonetelOrderRTOQueue implements Queueable, Database.AllowsCallouts {

    private List<Id> orderIds;

    public OzonetelOrderRTOQueue(List<Order> orders){
        orderIds = new List<Id>();
        for(Order o : orders){
            orderIds.add(o.Id);
        }
    }

    public OzonetelOrderRTOQueue(List<Id> orderIds){
        this.orderIds = orderIds;
    }

    public void execute(QueueableContext qc){
        try{
            if(orderIds == null || orderIds.isEmpty()) return;

            Id currentId = orderIds.remove(0);

            Order ord = [
                SELECT Id, Phone__c 
                FROM Order 
                WHERE Id = :currentId 
                LIMIT 1
            ];

            if(String.isNotBlank(ord.Phone__c)){
                sendWhatsApp(ord);
            }

            enqueueNext();

        }catch(Exception e){
            System.debug('Queue Error => ' + e.getMessage());
        }
    }

    private void enqueueNext(){
        if(!orderIds.isEmpty()){
            System.enqueueJob(new OzonetelOrderRTOQueue(orderIds));
        }
    }

    private void sendWhatsApp(Order ord){
        try{
            Ozontel_Whatsaap_Msg__c config = 
                Ozontel_Whatsaap_Msg__c.getInstance('battery_care_rto');

            if(config == null) return;

            HttpRequest req = new HttpRequest();
            req.setEndpoint(config.End_Point__c);
            req.setMethod('POST');
            req.setHeader('apikey', config.Api_Key__c);
            req.setHeader('Content-Type', 'application/json');

            String finalPhone = '91' + ord.Phone__c;

            Map<String, Object> bodyMap = new Map<String, Object>{
                'recipient' => new Map<String, Object>{
                    'id' => finalPhone
                },
                'kookoo_id' => 'OZNTLWA:918197205802',
                'type' => 'template',
                'header' => new Map<String, Object>{
                    'type' => 'document',
                    'document' => new Map<String, Object>{
                        'link' => 'https://s3.ap-south-1.amazonaws.com/ca.chat/images/403c63a48c2134b10deb0f308a1e815a.pdf',
                        'filename' => 'River Indie-Product Specs'
                    }
                },
                'template' => new Map<String, Object>{
                    'name' => config.Template_Name__c,
                    'language' => 'en_US',
                    'parameters' => new Map<String, Object>()
                }
            };

            req.setBody(JSON.serialize(bodyMap));

            Http http = new Http();
            HttpResponse res = http.send(req);

            handleResponse(req, res, ord.Phone__c);

        }catch(Exception e){
            insertLog(null, null, 'Failed', ord.Phone__c, e.getMessage());
        }
    }

    private void handleResponse(HttpRequest req, HttpResponse res, String phone){

        if(res == null){
            insertLog(req, null, 'Failed', phone, 'No Response');
            return;
        }

        Integer statusCode = res.getStatusCode();

        if(statusCode == 200 || statusCode == 201){

            Map<String,Object> responseMap = 
                (Map<String,Object>) JSON.deserializeUntyped(res.getBody());

            if(responseMap != null && responseMap.containsKey('status')){

                String status = String.valueOf(responseMap.get('status'));

                if(status != null && status.toLowerCase() == 'success'){
                    insertLog(req, res, 'Success', phone, null);
                }else{
                    insertLog(req, res, 'Failed', phone, res.getBody());
                }

            }else{
                insertLog(req, res, 'Failed', phone, res.getBody());
            }

        }else{
            insertLog(req, res, 'Failed', phone, res.getBody());
        }
    }

    private void insertLog(HttpRequest req, HttpResponse res, String status, String phone, String errorMsg){
        try{
            Integration_log__c logObj = new Integration_log__c();
            logObj.Integration_Type__c = 'WhatsApp Status';
            logObj.Request_Payload__c = req != null ? req.getBody() : null;
            logObj.Response_Payload__c = res != null ? res.getBody() : errorMsg;
            logObj.Phone__c = phone;
            logObj.Status__c = status;
            insert logObj;
        }catch(Exception e){
            System.debug('Log Insert Error => ' + e.getMessage());
        }
    }
}