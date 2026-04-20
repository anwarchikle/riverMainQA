@RestResource(urlMapping='/dms/opportunity')
global with sharing class DMSOpportunityAPI {

    global class RequestWrapper {
        public String dealerCode;
        public String branchCode;
        public String dmsCustomerId;
        public String dmsOpportunityId;

        public Customer customer;
        public Address address;
        public Lead lead;
        public Product product;
    }

    global class Customer {
        public String salutation;
        public String firstName;
        public String lastName;
        public String phone;
        public String email;
    }

    global class Address {
        public String countryCode;
        public String stateName;
        public String pinCode;
    }

    global class Lead {
        public String primarySourceCode;
        public String secondarySourceCode;
    }

    global class Product {
        public String productCode;
        public String productColorCode;
    }

    global class ResponseWrapper {
        public Boolean isSuccess;
        public List<String> errorList;
        public Data data;
    }
    
    global class UpdateResponseWrapper {
        public Boolean isSuccess;
        public List<String> errorList;
        public UpdateData data;
    }
    
    
    global class Data {
        public String dmsOpportunityId;
        public Id sfAccountId;
        public Id sfContactId;
        public Id sfOpportunityId;
    }
    
    global class UpdateData {
        public String dmsOpportunityId;
        public Id sfOpportunityId;
    }


    @HttpPost
    global static ResponseWrapper createOpportunity() {
    
        ResponseWrapper response = new ResponseWrapper();
        response.errorList = new List<String>();
    
        try {
    
            RequestWrapper req =
                (RequestWrapper) JSON.deserialize(
                    RestContext.request.requestBody.toString(),
                    RequestWrapper.class
                );
    
            Account acc;
    
            // -------------------------
            // UPSERT ACCOUNT (DMS Customer Id)
            // -------------------------
    
            List<Account> accList = [
                SELECT Id
                FROM Account
                WHERE DMS_Customer_Id__c = :req.dmsCustomerId
                LIMIT 1
            ];
    
            if(!accList.isEmpty()) {
                acc = accList[0];
    
                acc.Name = req.customer.firstName + ' ' + req.customer.lastName;
                acc.Phone = req.customer.phone;
    
                update acc;
    
            } else {
    
                acc = new Account();
                acc.Name = req.customer.firstName + ' ' + req.customer.lastName;
                acc.Phone = req.customer.phone;
                acc.DMS_Customer_Id__c = req.dmsCustomerId;
    
                insert acc;
            }
    
    
            // -------------------------
            // UPSERT CONTACT (PHONE)
            // -------------------------
    
            Contact con;
    
            List<Contact> conList = [
                SELECT Id, AccountId
                FROM Contact
                WHERE DMS_Customer_Id__c = :req.dmsCustomerId
                LIMIT 1
            ];
    
            if(!conList.isEmpty()) {
    
                con = conList[0];
    
                con.FirstName = req.customer.firstName;
                con.LastName = req.customer.lastName;
                con.Email = req.customer.email;
                con.Phone = req.customer.phone;
                con.AccountId = acc.Id;
    			
                update con;
    
            } else {
    
                con = new Contact();
                con.FirstName = req.customer.firstName;
                con.LastName = req.customer.lastName;
                con.Email = req.customer.email;
                con.Phone = req.customer.phone;
                con.AccountId = acc.Id;
    			con.DMS_Customer_Id__c = req.dmsCustomerId;
                insert con;
            }
    
    
            // -------------------------
            // UPSERT OPPORTUNITY
            // -------------------------
            
            Opportunity opp;
            
            List<Opportunity> oppList = [
                SELECT Id
                FROM Opportunity
                WHERE DMS_Opportunity_Id__c = :req.dmsOpportunityId
                LIMIT 1
            ];
            
            if(!oppList.isEmpty()) {
                
                opp = oppList[0];
                
                opp.Name = req.customer.firstName + ' ' + req.customer.lastName;
                opp.AccountId = acc.Id;
                opp.StageName = 'New';
                opp.CloseDate = Date.today().addDays(30);
                opp.LeadSource = req.lead.primarySourceCode;
                opp.Lead_Secondary_Source__c = req.lead.secondarySourceCode;
                
                update opp;
                
            } else {
                
                opp = new Opportunity();
                opp.Name = req.customer.firstName + ' ' + req.customer.lastName;
                opp.AccountId = acc.Id;
                opp.StageName = 'New';
                opp.CloseDate = Date.today().addDays(30);
                opp.DMS_Opportunity_Id__c = req.dmsOpportunityId;
                opp.LeadSource = req.lead.primarySourceCode;
                opp.Lead_Secondary_Source__c = req.lead.secondarySourceCode;
                
                insert opp;
            }
    
    
            // -------------------------
            // RESPONSE
            // -------------------------
    
            response.isSuccess = true;
            response.data = new Data();
            response.data.dmsOpportunityId = req.dmsOpportunityId;
            response.data.sfAccountId = acc.Id;
            response.data.sfContactId = con.Id;
            response.data.sfOpportunityId = opp.Id;
    
        }
        catch(Exception e) {
    
            response.isSuccess = false;
            response.errorList.add(e.getMessage());
        }
    
        return response;
    }
    
    
    @HttpPatch
    global static UpdateResponseWrapper updateOpportunity() {
    
        UpdateResponseWrapper response = new UpdateResponseWrapper();
        response.errorList = new List<String>();
    
        try {
    
            // 1. Parse request body
            String requestBody = RestContext.request.requestBody.toString();
            
            System.debug('Request body -- '+requestBody);
    
            if (String.isBlank(requestBody)) {
                response.isSuccess = false;
                response.errorList.add('Request body cannot be empty');
                return response;
            }
    
            Map<String, Object> reqMap =
                (Map<String, Object>) JSON.deserializeUntyped(requestBody);
    
            // 2. Get dmsOpportunityId from body
            String dmsOppId = (String) reqMap.get('dmsOpportunityId');
    
            if (String.isBlank(dmsOppId)) {
                response.isSuccess = false;
                response.errorList.add('dmsOpportunityId is required');
                return response;
            }
    
            // 3. Fetch Opportunity
            List<Opportunity> oppList = [
                SELECT Id, StageName
                FROM Opportunity
                WHERE DMS_Opportunity_Id__c = :dmsOppId
                LIMIT 1
            ];
    
            if (oppList.isEmpty()) {
                response.isSuccess = false;
                response.errorList.add('Opportunity not found');
                return response;
            }
    
            Opportunity opp = oppList[0];
            Boolean isUpdated = false;
    
            // 4. PATCH logic
    
            if (reqMap.containsKey('stage') && reqMap.get('stage') != null) {
                opp.StageName = (String) reqMap.get('stage');
                isUpdated = true;
            }
    
            // 5. Avoid empty updates
            if (!isUpdated) {
                response.isSuccess = false;
                response.errorList.add('No valid fields provided for update');
                return response;
            }
    
            update opp;
    
            // 6. Response
            response.isSuccess = true;
            response.data = new UpdateData();
            response.data.dmsOpportunityId = dmsOppId;
            response.data.sfOpportunityId = opp.Id;
    
        } catch (Exception e) {
    
            response.isSuccess = false;
            response.errorList.add(e.getMessage());
        }
    
        return response;
    }
}