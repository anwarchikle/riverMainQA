@RestResource(urlMapping='/OzonetelUpdateRideType')
global class OzonetelUpdateRideType {

    @HttpPost
    global static String updateRideType() {
        try{
            RestRequest req = RestContext.request;
            String requestBody = req.requestBody.toString();
            
            Map<String, Object> input = (Map<String, Object>) JSON.deserializeUntyped(requestBody);
            
            String phone = (String) input.get('phone');
            String rideType = (String) input.get('rideType');
            
            if(String.isBlank(phone)){
                return 'Phone is required';
            }
            
            if(phone.startsWith('91') && phone.length() > 10){
                phone = phone.substring(2);
            }
            
            List<Test_Drive__c> tdList = [
                SELECT Id, Ride_Type__c, Lead__r.Phone, Opportunity__r.Phone__c, Opportunity__r.Account.Phone FROM Test_Drive__c WHERE 
                Lead__r.Phone = :phone OR Opportunity__r.Phone__c = :phone OR Opportunity__r.Account.Phone = :phone ORDER BY CreatedDate DESC LIMIT 1];
            
            if(tdList.isEmpty()){
                return 'No Test Drive found';
            }
            
            Test_Drive__c td = tdList[0];
            
            if(!String.isBlank(rideType)){
                td.Ride_Type__c = rideType;
                update td;
            }
            
            return 'Ride Type Updated Successfully';
            
        }catch(Exception e){
            return 'Error: ' + e.getMessage();
        }
    }
}