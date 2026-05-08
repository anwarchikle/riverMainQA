@RestResource(urlMapping='/dms/booking/*')
global with sharing class DMSBookingAPI {

    /*
    =========================================
    REQUEST WRAPPER
    =========================================
    */
    global class BookingRequestWrapper {
        public String dmsBookingId;
        public String branchCode;
        public String sfOpportunityId;
        public String sfAccountId;
        public String sfContactId;
        public Date bookingDate;
        public String status;

        public Decimal discountOnExShowroomPrice;
        public Decimal grandTotal;
        public Boolean internalPurchase;
        public String asmComments;

        public Customer customer;
        public Vehicle vehicle;
        public List<ProductRequest> products;
        public PaymentRequest payment;
        public Finance finance;
        public Offer offer;
        public Insurance insurance;
        public Subsidy subsidy;
        public Charges charges;
        public List<InvoiceWrapper> invoices;
        public RTO rto;
        public Warranty warranty;
    }
    
    
    global class BookingPatchRequestWrapper {
        public String dmsBookingId;
        public String sfBookingId;
        public String status;
        public String reason;
        public Date requestDate;
        public Date cancelledDate;
        public Decimal refundAmount;
        public String refundStatus;
    }

    /*
    =========================================
    INNER CLASSES
    =========================================
    */

    global class Customer {
        public String salutation;
        public String firstName;
        public String lastName;
        public String phone;
        public String email;
    }

    global class Vehicle {
        public String vin;
        public String motorNo;
        public String batteryNo;
        public String chargerNo;
    }

    global class ProductRequest {
        public String productCode;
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

    global class PaymentRequest {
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

    global class Finance {
        public String financeCode;
        public Date startDate;
        public String approvalStatus;
        public Decimal emiAmount;
        public Decimal loanTenure;
        public Decimal financedAmount;
    }

    global class Offer {
        public String employeeId;
        public Decimal offerAmount;
        public String offerDescription;
    }

    global class Insurance {
        public String insurerCode;
        public Decimal amount;
        public String policyNumber;
        public String filePath;
        public String fileName;
        public Date startDate;
        public Date endDate;
    }

    global class Subsidy {
        public String code;
        public Decimal amount;
        public Boolean eligibleForSubsidy;
        public Decimal stateGovtSubsidy;
    }

    global class Charges {
        public Decimal transportationCharges;
        public Decimal handlingCharges;
        public Decimal baseHandlingCharges;
    }

    global class InvoiceWrapper {
        public String invoiceNo;
        public String type;
        public String irnNo;
        public Date invoiceDate;
        public Date invoiceGeneratedDate;
        public Datetime irnGeneratedDateTime;
        public Decimal grandTotal;
        public String filePath;
        public String fileName;
        public List<InvoiceLineItem> invoiceLineItems;
    }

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

    global class RTO {
        public String receiptNo;
        public Decimal rtoCharges;
    }

    global class Warranty {
        public Decimal amount;
    }

    /*
    =========================================
    RESPONSE WRAPPER 
    =========================================
    */
    global class BookingResponseWrapper {
        public Boolean isSuccess;
        public List<String> errorList;
        public ResponseData data;
    }
    
    global class ResponseData {
        public String sfBookingId;
    }

    /*
    =========================================
    SIMPLE POST METHOD (ONLY DESERIALIZE)
    =========================================
    */
    @HttpPost
    global static BookingResponseWrapper createBooking() {
        
        BookingResponseWrapper response = new BookingResponseWrapper();
        response.isSuccess = false;
        response.errorList = new List<String>();
    
        try {
            String requestBody = RestContext.request.requestBody.toString();
            
            if (String.isBlank(requestBody)) {
                response.errorList.add('Request body cannot be empty');
                return response;
            }
    
            BookingRequestWrapper req =
                (BookingRequestWrapper) JSON.deserialize(
                    requestBody,
                    BookingRequestWrapper.class
                );
    
            Order order = new Order();
            order.AccountId = req.sfAccountId;
            order.Contact__c = req.sfContactId;
            order.OpportunityId = req.sfOpportunityId;
            order.EffectiveDate = req.bookingDate;
            order.Status__c  = req.status;
            order.Status = req.status;
    
            insert order;
    
            response.isSuccess = true;
    
            ResponseData data = new ResponseData();
            data.sfBookingId = order.Id;
            response.data = data;
    
        } 
        catch (DmlException e) {
    
            // 🔥 Extract clean Salesforce validation errors
            for (Integer i = 0; i < e.getNumDml(); i++) {
                response.errorList.add(e.getDmlMessage(i));
            }
    
            response.data = null;
        } 
        catch (Exception e) {
    
            // ⚠️ Optional: either expose or hide
            response.errorList.add('Unexpected error occurred');
            response.data = null;
    
            // 🔥 Better: log internally
            System.debug('Unexpected error: ' + e.getMessage());
        }
    
        return response;
    }
    
    
    @HttpPatch
    global static BookingResponseWrapper updateBooking() {
    
        BookingResponseWrapper response = new BookingResponseWrapper();
        response.isSuccess = false;
        response.errorList = new List<String>();
    
        try {
            String requestBody = RestContext.request.requestBody.toString();
    
            if (String.isBlank(requestBody)) {
                response.errorList.add('Request body cannot be empty');
                return response;
            }
    
            BookingPatchRequestWrapper req =
                (BookingPatchRequestWrapper) JSON.deserialize(
                    requestBody,
                    BookingPatchRequestWrapper.class
                );
    
            if (String.isBlank(req.sfBookingId)) {
                response.errorList.add('sfBookingId is required');
                return response;
            }
    
            // 🔍 Fetch existing Order
            Order order = [
                SELECT Id, Status, Status__c
                FROM Order
                WHERE Id = :req.sfBookingId
                LIMIT 1
            ];
    
            // ✏️ Update fields
            if (req.status != null) {
                order.Status = req.status;
                order.Status__c = req.status;
            }
    
            if (req.reason != null) {
                order.Reason_for_Cancellation__c  = req.reason;
            }
    		/*
            if (req.cancelledDate != null) {
                order.Cancellation_Date__c = req.cancelledDate;
            }
    
            if (req.requestDate != null) {
                order.Cancellation_Request_Date__c = req.requestDate;
            }
    
            if (req.refundAmount != null) {
                order.Refund_Amount__c = req.refundAmount;
            }
    
            if (req.refundStatus != null) {
                order.Refund_Status__c = req.refundStatus;
            }*/
    
            update order;
    
            response.isSuccess = true;
    
            ResponseData data = new ResponseData();
            data.sfBookingId = order.Id;
            response.data = data;
    
        } 
        catch (QueryException e) {
            response.errorList.add('Booking not found');
        }
        catch (DmlException e) {
            for (Integer i = 0; i < e.getNumDml(); i++) {
                response.errorList.add(e.getDmlMessage(i));
            }
        } 
        catch (Exception e) {
            response.errorList.add('Unexpected error occurred');
            System.debug('Unexpected error: ' + e.getMessage());
        }
    
        return response;
    }
}