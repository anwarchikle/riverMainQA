@RestResource(urlMapping='/dms/payments')
global with sharing class DMSOrderPaymentService {
    
    /*
    =========================================
    WRAPPERS
    =========================================
    */
    global class PaymentRequestWrapper {
        global String sfOrderId;
        global String sfpaymentId;
        global PaymentDetails payment;
    }

    global class PaymentDetails {
        global Date paymentDate;
        global String modeCode;
        global Decimal amount;
        global String modeReferenceNo;
        global Date modeReferenceDate;
        global String narration;
        global String dmsPaymentId;
        global String paymentReceiptURL;
        global String status;
    }

    global class BaseResponse {
        public Boolean isSuccess;
        public List<String> errorList;
        public PaymentResponseData data;
    }

    global class PaymentResponseData {
        public String sfPaymentId;
    }

    private class PaymentProcessingResult {
        public Id paymentId;
        public Id orderPaymentId;
        public String action;
    }

    private class PaymentApiException extends Exception {}

    /*
    =========================================
    POST METHOD
    =========================================
    */
    @HttpPost
    global static BaseResponse processPayment() {

        BaseResponse response = new BaseResponse();
        response.isSuccess = false;
        response.errorList = new List<String>();

        Savepoint sp = Database.setSavepoint();

        try {
            String requestBody = RestContext.request.requestBody.toString();

            if (String.isBlank(requestBody)) {
                response.errorList.add('Request body cannot be empty');
                return response;
            }

            PaymentRequestWrapper paymentRequest =
                (PaymentRequestWrapper) JSON.deserialize(
                    requestBody,
                    PaymentRequestWrapper.class
                );

            validateRequest(paymentRequest);

            PaymentProcessingResult result =
                upsertPaymentAndOrderPayment(paymentRequest);

            // ✅ SUCCESS
            response.isSuccess = true;

            PaymentResponseData data = new PaymentResponseData();
            data.sfPaymentId = String.valueOf(result.paymentId);

            response.data = data;
        }
        catch (PaymentApiException e) {

            Database.rollback(sp);
            response.errorList.add(e.getMessage());
            response.data = null;
        }
        catch (DmlException e) {

            Database.rollback(sp);

            for (Integer i = 0; i < e.getNumDml(); i++) {
                response.errorList.add(e.getDmlMessage(i));
            }

            response.data = null;
        }
        catch (Exception e) {

            Database.rollback(sp);

            response.errorList.add('Unexpected error occurred');
            response.data = null;

            System.debug('Unexpected error: ' + e.getMessage());
        }

        return response;
    }

    /*
    =========================================
    UPSERT LOGIC
    =========================================
    */
    private static PaymentProcessingResult upsertPaymentAndOrderPayment(
        PaymentRequestWrapper paymentRequest
    ) {
        PaymentProcessingResult result = new PaymentProcessingResult();

        Id orderId = parseRequiredId(paymentRequest.sfOrderId, 'sfOrderId');
        validateOrder(orderId);

        PaymentDetails p = paymentRequest.payment;

        List<Order_Payment__c> existingOrderPayments = [
            SELECT Id, DMS_Payment_Id__c, Payments__c
            FROM Order_Payment__c
            WHERE DMS_Payment_Id__c = :p.dmsPaymentId
            LIMIT 1
        ];

        Boolean isUpdate = !existingOrderPayments.isEmpty();

        Payment__c paymentRecord;
        Order_Payment__c orderPaymentRecord;

        if (isUpdate) {

            orderPaymentRecord = existingOrderPayments[0];

            if (orderPaymentRecord.Payments__c != null) {
                paymentRecord = new Payment__c(Id = orderPaymentRecord.Payments__c);
            } else {
                paymentRecord = new Payment__c();
            }

            result.action = 'UPDATED';
        } else {

            orderPaymentRecord = new Order_Payment__c();
            orderPaymentRecord.DMS_Payment_Id__c = p.dmsPaymentId;
            orderPaymentRecord.Order__c = orderId;

            paymentRecord = new Payment__c();

            result.action = 'CREATED';
        }

        // 🔁 Map fields
        mapPaymentFields(paymentRecord, paymentRequest);

        // 💾 Save Payment
        if (paymentRecord.Id == null) {
            insert paymentRecord;
        } else {
            update paymentRecord;
        }

        // ✅ Only insert Order_Payment__c if NEW
        if (!isUpdate) {

            orderPaymentRecord.Payments__c = paymentRecord.Id;

            safePut(orderPaymentRecord, 'Amount1__c', p.amount);
            safePut(orderPaymentRecord, 'Payment_Date__c', p.paymentDate);
            safePut(orderPaymentRecord, 'Type__c', 'Booking Amount');

            insert orderPaymentRecord;
        }

        result.paymentId = paymentRecord.Id;
        result.orderPaymentId = orderPaymentRecord != null ? orderPaymentRecord.Id : null;

        return result;
    }

    /*
    =========================================
    FIELD MAPPING
    =========================================
    */
    private static void mapPaymentFields(
        Payment__c paymentRecord,
        PaymentRequestWrapper paymentRequest
    ) {
        PaymentDetails p = paymentRequest.payment;

        String transactionId = String.isNotBlank(p.modeReferenceNo)
            ? p.modeReferenceNo
            : p.dmsPaymentId;

        paymentRecord.Payment_Date__c = p.paymentDate;
        paymentRecord.Amount__c = p.amount;
        paymentRecord.Payment_Status__c = p.status;
        paymentRecord.Payment_Receipt_URL__c = p.paymentReceiptURL;
        paymentRecord.Transaction_Id__c = transactionId;

        safePut(paymentRecord, 'Mode_Of_Payment__c', p.modeCode);
        safePut(paymentRecord, 'Bank_Reference_Number__c', p.modeReferenceNo);
        safePut(paymentRecord, 'Description__c', p.narration);
        safePut(paymentRecord, 'Payment_Mode_Reference_Date__c', p.modeReferenceDate);
        safePut(paymentRecord, 'DMS_Payment_Id__c', p.dmsPaymentId);
    }

    /*
    =========================================
    VALIDATION
    =========================================
    */
    private static void validateRequest(PaymentRequestWrapper req) {

        if (req == null) {
            throw new PaymentApiException('Invalid request payload');
        }

        if (String.isBlank(req.sfOrderId)) {
            throw new PaymentApiException('sfOrderId is required');
        }

        if (req.payment == null) {
            throw new PaymentApiException('payment object is required');
        }

        if (req.payment.paymentDate == null) {
            throw new PaymentApiException('paymentDate is required');
        }

        if (req.payment.amount == null || req.payment.amount <= 0) {
            throw new PaymentApiException('amount must be greater than 0');
        }

        if (String.isBlank(req.payment.dmsPaymentId)) {
            throw new PaymentApiException('dmsPaymentId is required');
        }

        if (String.isBlank(req.payment.paymentReceiptURL)) {
            throw new PaymentApiException('paymentReceiptURL is required');
        }
    }

    private static void validateOrder(Id orderId) {
        if ([SELECT Id FROM Order WHERE Id = :orderId LIMIT 1].isEmpty()) {
            throw new PaymentApiException('No Order found for sfOrderId: ' + orderId);
        }
    }

    private static Id parseRequiredId(String value, String fieldName) {
        if (String.isBlank(value)) {
            throw new PaymentApiException(fieldName + ' is required');
        }
        try {
            return (Id) value;
        } catch (Exception e) {
            throw new PaymentApiException(fieldName + ' is not a valid Salesforce Id');
        }
    }

    /*
    =========================================
    SAFE PUT
    =========================================
    */
    private static void safePut(SObject record, String fieldApiName, Object value) {

        if (record == null || String.isBlank(fieldApiName) || value == null) return;

        Map<String, Schema.SObjectField> fieldMap =
            record.getSObjectType().getDescribe().fields.getMap();

        if (!fieldMap.containsKey(fieldApiName)) return;

        Schema.DescribeFieldResult fieldDescribe =
            fieldMap.get(fieldApiName).getDescribe();

        Boolean isExisting = record.Id != null;

        if (isExisting && !fieldDescribe.isUpdateable()) return;
        if (!isExisting && !fieldDescribe.isCreateable()) return;

        record.put(fieldApiName, value);
    }

    
}