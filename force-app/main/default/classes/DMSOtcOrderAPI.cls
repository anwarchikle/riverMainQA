@RestResource(urlMapping='/dms/otc-order/*')
global with sharing class DMSOtcOrderAPI {

    /*
    =========================================
    REQUEST WRAPPER
    =========================================
    */
    global class OtcOrderRequestWrapper {
        public String dmsInvoiceNo;
        public String branchCode;
        public String sfAccountId;
        public String sfContactId;

        public Date invoiceDate;
        public Date invoiceGeneratedDate;
        public Datetime irnGeneratedDateTime;

        public Decimal grandTotal;
        public String filePath;
        public String fileName;
        public String status;

        public List<InvoiceLineItem> invoiceLineItems;
        public Payment payment;
        public Offer offer;
    }

    /*
    =========================================
    INNER CLASSES
    =========================================
    */
    global class InvoiceLineItem {
        public String productCode;
        public String hsnCode;
        public Decimal quantity;
        public Decimal unitPrice;

        public Decimal igstAmount;
        public Decimal cgstAmount;
        public Decimal sgstAmount;

        public Decimal igstPercent;
        public Decimal cgstPercent;
        public Decimal sgstPercent;

        public Decimal totalAmount;
        public Decimal discountAmount;
    }

    global class Payment {
        public Date paymentDate;
        public String modeCode;
        public Decimal amount;
        public String modeReferenceNo;
        public Date modeReferenceDate;
        public String narration;
        public String dmsPaymentId;
        public String paymentReceiptURL;
        public String status;
    }

    global class Offer {
        public String employeeId;
        public Decimal offerAmount;
        public String offerDescription;
    }

    /*
    =========================================
    RESPONSE WRAPPER
    =========================================
    */
    global class OtcOrderResponseWrapper {
        public Boolean isSuccess;
        public List<String> errorList;
        public ResponseData data;
    }

    global class ResponseData {
        public String sfOrderId;
    }

    /*
    =========================================
    POST METHOD (DESERIALIZE ONLY)
    =========================================
    */
    @HttpPost
    global static OtcOrderResponseWrapper createOtcOrder() {

        OtcOrderResponseWrapper response = new OtcOrderResponseWrapper();
        response.isSuccess = false;
        response.errorList = new List<String>();

        try {
            String requestBody = RestContext.request.requestBody.toString();

            if (String.isBlank(requestBody)) {
                response.errorList.add('Request body cannot be empty');
                return response;
            }

            OtcOrderRequestWrapper req =
                (OtcOrderRequestWrapper) JSON.deserialize(
                    requestBody,
                    OtcOrderRequestWrapper.class
                );

            // 🔹 Placeholder logic (will implement later)
            Order order = new Order();
            order.AccountId = req.sfAccountId;
            order.EffectiveDate = req.invoiceDate;
            order.Status = req.status;

            insert order;

            response.isSuccess = true;

            ResponseData data = new ResponseData();
            data.sfOrderId = order.Id;
            response.data = data;

        } 
        catch (DmlException e) {

            for (Integer i = 0; i < e.getNumDml(); i++) {
                response.errorList.add(e.getDmlMessage(i));
            }

            response.data = null;
        } 
        catch (Exception e) {

            response.errorList.add('Unexpected error occurred');
            response.data = null;

            System.debug('Unexpected error: ' + e.getMessage());
        }

        return response;
    }
}