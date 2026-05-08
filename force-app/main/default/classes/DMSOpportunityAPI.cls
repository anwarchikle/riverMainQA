@RestResource(urlMapping='/dms/opportunity')
global with sharing class DMSOpportunityAPI {

    // =====================================================
    // REQUEST WRAPPERS
    // =====================================================
    global class RequestWrapper {
        public String branchCode;
        public String dmsCustomerId;
        public String dmsOpportunityId;
        public Date expectedCloseDate;
        
        public Customer customer;
        public Address address;
        public Lead lead;
        public Product product;
        public Followup followup;
    }
    
    global class Customer {
        public String salutation;
        public String firstName;
        public String lastName;
        public String phone;
        public String email;
    }
    
    global class Address {
        public String street;
        public String city;
        public String stateName;
        public String countryCode;
        public String postalCode;
    }

    global class Lead {
        public String primarySourceCode;
        public String secondarySourceCode;
    }

    global class Product {
        public String productCode;
    }

    global class Followup {
        public String dmsFollowupId;
        public String followupName;
        public Datetime followupDate;
        public String description;
        public String status;
    }

    // =====================================================
    // RESPONSE WRAPPERS
    // =====================================================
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
        public Id sfFollowupId;
    }

    global class UpdateData {
        public String dmsOpportunityId;
        public Id sfOpportunityId;
    }

    // =====================================================
    // POST - CREATE / UPDATE OPPORTUNITY WITH FOLLOWUP
    // =====================================================
    @HttpPost
    global static ResponseWrapper createOpportunity() {

        ResponseWrapper response = new ResponseWrapper();
        response.errorList = new List<String>();

        try {
            String requestBody = RestContext.request.requestBody.toString();

            if (String.isBlank(requestBody)) {
                response.isSuccess = false;
                response.errorList.add('Request body cannot be empty');
                return response;
            }

            RequestWrapper req =
                (RequestWrapper) JSON.deserialize(
                    requestBody,
                    RequestWrapper.class
                );

            // -------------------------
            // VALIDATIONS
            // -------------------------
            List<String> validationErrors = validateCreateRequest(req);

            if (!validationErrors.isEmpty()) {
                response.isSuccess = false;
                response.errorList.addAll(validationErrors);
                return response;
            }

            Account acc;

            // -------------------------
            // UPSERT ACCOUNT
            // -------------------------
            List<Account> accList = [
                SELECT Id
                FROM Account
                WHERE DMS_Customer_Id__c = :req.dmsCustomerId
                LIMIT 1
            ];

            if (!accList.isEmpty()) {
                acc = accList[0];
                acc.Name = buildFullName(req.customer.firstName, req.customer.lastName);
                acc.Phone = req.customer.phone;
                update acc;
            } else {
                acc = new Account();
                acc.Name = buildFullName(req.customer.firstName, req.customer.lastName);
                acc.Phone = req.customer.phone;
                acc.DMS_Customer_Id__c = req.dmsCustomerId;
                insert acc;
            }

            // -------------------------
            // UPSERT CONTACT
            // -------------------------
            Contact con;

            List<Contact> conList = [
                SELECT Id, AccountId
                FROM Contact
                WHERE DMS_Customer_Id__c = :req.dmsCustomerId
                LIMIT 1
            ];

            if (!conList.isEmpty()) {
                con = conList[0];
                con.FirstName = req.customer.firstName;
                con.LastName = String.isBlank(req.customer.lastName)
                    ? 'Unknown'
                    : req.customer.lastName;
                con.Email = req.customer.email;
                con.Phone = req.customer.phone;
                con.AccountId = acc.Id;
                update con;
            } else {
                con = new Contact();
                con.FirstName = req.customer.firstName;
                con.LastName = String.isBlank(req.customer.lastName)
                    ? 'Unknown'
                    : req.customer.lastName;
                con.Email = req.customer.email;
                con.Phone = req.customer.phone;
                con.AccountId = acc.Id;
                con.DMS_Customer_Id__c = req.dmsCustomerId;
                insert con;
            }

            // -------------------------
            // GET STANDARD PRICEBOOK
            // -------------------------
            Pricebook2 standardPricebook = [
                SELECT Id, IsActive
                FROM Pricebook2
                WHERE IsStandard = true
                LIMIT 1
            ];

            if (!standardPricebook.IsActive) {
                standardPricebook.IsActive = true;
                update standardPricebook;
            }

            Id standardPricebookId = standardPricebook.Id;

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

            if (!oppList.isEmpty()) {
                opp = oppList[0];
                opp.Name = buildFullName(req.customer.firstName, req.customer.lastName);
                opp.AccountId = acc.Id;
                opp.StageName = 'New';
                opp.CloseDate = req.expectedCloseDate;
                opp.LeadSource = req.lead.primarySourceCode;
                opp.Lead_Secondary_Source__c = req.lead.secondarySourceCode;
                opp.Pricebook2Id = standardPricebookId;
                update opp;
            } else {
                opp = new Opportunity();
                opp.Name = buildFullName(req.customer.firstName, req.customer.lastName);
                opp.AccountId = acc.Id;
                opp.StageName = 'New';
                opp.CloseDate = req.expectedCloseDate;
                opp.DMS_Opportunity_Id__c = req.dmsOpportunityId;
                opp.LeadSource = req.lead.primarySourceCode;
                opp.Lead_Secondary_Source__c = req.lead.secondarySourceCode;
                opp.Pricebook2Id = standardPricebookId;
                insert opp;
            }

            // -------------------------
            // CREATE OPPORTUNITY LINE ITEM
            // -------------------------
            if (req.product != null && !String.isBlank(req.product.productCode)) {

                List<PricebookEntry> pbeList = [
                    SELECT Id, Product2Id, UnitPrice
                    FROM PricebookEntry
                    WHERE Pricebook2Id = :standardPricebookId
                    AND Product2.ProductCode = :req.product.productCode
                    AND IsActive = true
                    LIMIT 1
                ];

                if (!pbeList.isEmpty()) {

                    PricebookEntry pbe = pbeList[0];

                    List<OpportunityLineItem> oliList = [
                        SELECT Id
                        FROM OpportunityLineItem
                        WHERE OpportunityId = :opp.Id
                        AND PricebookEntryId = :pbe.Id
                        LIMIT 1
                    ];

                    if (oliList.isEmpty()) {
                        OpportunityLineItem oli = new OpportunityLineItem();
                        oli.OpportunityId = opp.Id;
                        oli.PricebookEntryId = pbe.Id;
                        oli.Quantity = 1;
                        oli.UnitPrice = 0;
                        insert oli;
                    }

                } else {
                    response.isSuccess = false;
                    response.errorList.add(
                        'No active PricebookEntry found for product code: ' +
                        req.product.productCode
                    );
                    return response;
                }
            }

            // -------------------------
            // UPSERT FOLLOW-UP
            // -------------------------
            Id sfFollowupId;

            if (req.followup != null && !String.isBlank(req.followup.dmsFollowupId)) {

                Follow_Up__c followupRec;
                Boolean isInsertFollowup = false;

                List<Follow_Up__c> existingFollowups = [
                    SELECT Id
                    FROM Follow_Up__c
                    WHERE DMS_followup__c = :req.followup.dmsFollowupId
                    LIMIT 1
                ];

                if (!existingFollowups.isEmpty()) {
                    followupRec = existingFollowups[0];
                } else {
                    followupRec = new Follow_Up__c();
                    followupRec.DMS_followup__c = req.followup.dmsFollowupId;
                    isInsertFollowup = true;
                }

                followupRec.Opportunity__c = opp.Id;
                followupRec.Name = req.followup.followupName;
                followupRec.Follow_Up_Date__c = req.followup.followupDate;
                followupRec.Description__c = req.followup.description;
                followupRec.Status__c = req.followup.status;

                if (isInsertFollowup) {
                    insert followupRec;
                } else {
                    update followupRec;
                }

                sfFollowupId = followupRec.Id;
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
            response.data.sfFollowupId = sfFollowupId;

        } catch (Exception e) {
            response.isSuccess = false;
            response.errorList.add(e.getMessage());
        }

        return response;
    }

    // =====================================================
    // PATCH - UPDATE OPPORTUNITY
    // =====================================================
    @HttpPatch
    global static UpdateResponseWrapper updateOpportunity() {
    
        UpdateResponseWrapper response = new UpdateResponseWrapper();
        response.errorList = new List<String>();
    
        try {
    
            String requestBody = RestContext.request.requestBody.toString();
            System.debug('Request body -- ' + requestBody);
    
            if (String.isBlank(requestBody)) {
                response.isSuccess = false;
                response.errorList.add('Request body cannot be empty');
                return response;
            }
    
            Map<String, Object> reqMap =
                (Map<String, Object>) JSON.deserializeUntyped(requestBody);
    
            String dmsOppId = (String) reqMap.get('dmsOpportunityId');
    
            if (String.isBlank(dmsOppId)) {
                response.isSuccess = false;
                response.errorList.add('dmsOpportunityId is required');
                return response;
            }
    
            // -------------------------
            // FETCH OPPORTUNITY
            // -------------------------
            List<Opportunity> oppList = [
                SELECT Id, StageName, Pricebook2Id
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
    
            // -------------------------
            // UPDATE STAGE
            // -------------------------
            if (reqMap.containsKey('stage') && reqMap.get('stage') != null) {
                opp.StageName = (String) reqMap.get('stage');
                isUpdated = true;
            }
    
            // -------------------------
            // HANDLE PRODUCT UPDATE
            // -------------------------
            if (reqMap.containsKey('product') && reqMap.get('product') != null) {
    
                Map<String, Object> productMap =
                    (Map<String, Object>) reqMap.get('product');
    
                String productCode = (String) productMap.get('productCode');
    
                if (!String.isBlank(productCode)) {
    
                    // Ensure pricebook exists
                    if (opp.Pricebook2Id == null) {
                        Pricebook2 pb = [
                            SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1
                        ];
                        opp.Pricebook2Id = pb.Id;
                    }
    
                    // Get PricebookEntry for new product
                    List<PricebookEntry> pbeList = [
                        SELECT Id, UnitPrice
                        FROM PricebookEntry
                        WHERE Pricebook2Id = :opp.Pricebook2Id
                        AND Product2.ProductCode = :productCode
                        AND IsActive = true
                        LIMIT 1
                    ];
    
                    if (pbeList.isEmpty()) {
                        response.isSuccess = false;
                        response.errorList.add(
                            'No active PricebookEntry found for product code: ' + productCode
                        );
                        return response;
                    }
    
                    PricebookEntry newPbe = pbeList[0];
    
                    // Get existing OLIs
                    List<OpportunityLineItem> existingOLI = [
                        SELECT Id, PricebookEntryId
                        FROM OpportunityLineItem
                        WHERE OpportunityId = :opp.Id
                    ];
    
                    Boolean sameProductExists = false;
    
                    for (OpportunityLineItem oli : existingOLI) {
                        if (oli.PricebookEntryId == newPbe.Id) {
                            sameProductExists = true;
                            break;
                        }
                    }
    
                    // If different product → replace
                    if (!sameProductExists) {
    
                        if (!existingOLI.isEmpty()) {
                            delete existingOLI;
                        }
    
                        OpportunityLineItem newOli = new OpportunityLineItem();
                        newOli.OpportunityId = opp.Id;
                        newOli.PricebookEntryId = newPbe.Id;
                        newOli.Quantity = 1;
                        newOli.UnitPrice = 0;
    
                        insert newOli;
    
                        isUpdated = true;
                    }
                }
            }
    
            // -------------------------
            // FINAL VALIDATION
            // -------------------------
            if (!isUpdated) {
                response.isSuccess = false;
                response.errorList.add('No valid fields provided for update');
                return response;
            }
    
            // -------------------------
            // SAVE OPPORTUNITY
            // -------------------------
            update opp;
    
            // -------------------------
            // RESPONSE
            // -------------------------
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

    // =====================================================
    // VALIDATION METHOD
    // =====================================================
    private static List<String> validateCreateRequest(RequestWrapper req) {

        List<String> errors = new List<String>();

        if (req == null) {
            errors.add('Invalid request body');
            return errors;
        }

        if (String.isBlank(req.branchCode)) {
            errors.add('branchCode is required');
        }

        if (String.isBlank(req.dmsCustomerId)) {
            errors.add('dmsCustomerId is required');
        }

        if (String.isBlank(req.dmsOpportunityId)) {
            errors.add('dmsOpportunityId is required');
        }

        if (req.expectedCloseDate == null) {
            errors.add('expectedCloseDate is required');
        }

        if (req.customer == null) {
            errors.add('customer is required');
        } else {
            if (String.isBlank(req.customer.firstName) && String.isBlank(req.customer.lastName)) {
                errors.add('customer firstName or lastName is required');
            }

            if (String.isBlank(req.customer.phone)) {
                errors.add('customer phone is required');
            }
        }

        if (req.address == null) {
            errors.add('address is required');
        } else {
            if (String.isBlank(req.address.countryCode)) {
                errors.add('address.countryCode is required');
            }

            if (String.isBlank(req.address.stateName)) {
                errors.add('address.stateName is required');
            }

            if (String.isBlank(req.address.postalCode)) {
                errors.add('address.postalCode is required');
            }
        }

        if (req.lead == null) {
            errors.add('lead is required');
        } else {
            if (String.isBlank(req.lead.primarySourceCode)) {
                errors.add('lead.primarySourceCode is required');
            }

            if (String.isBlank(req.lead.secondarySourceCode)) {
                errors.add('lead.secondarySourceCode is required');
            }
        }

        if (req.product == null) {
            errors.add('product is required');
        } else {
            if (String.isBlank(req.product.productCode)) {
                errors.add('product.productCode is required');
            }
        }

        if (req.followup == null) {
            errors.add('followup is required');
        } else {
            if (String.isBlank(req.followup.dmsFollowupId)) {
                errors.add('followup.dmsFollowupId is required');
            }

            if (String.isBlank(req.followup.followupName)) {
                errors.add('followup.followupName is required');
            }

            if (req.followup.followupDate == null) {
                errors.add('followup.followupDate is required');
            }

            if (String.isBlank(req.followup.status)) {
                errors.add('followup.status is required');
            }
        }

        return errors;
    }

    // =====================================================
    // HELPER METHOD
    // =====================================================
    private static String buildFullName(String firstName, String lastName) {

        String fullName = '';

        if (!String.isBlank(firstName)) {
            fullName += firstName;
        }

        if (!String.isBlank(lastName)) {
            fullName += String.isBlank(fullName) ? lastName : ' ' + lastName;
        }

        return String.isBlank(fullName) ? 'DMS Customer' : fullName;
    }
}