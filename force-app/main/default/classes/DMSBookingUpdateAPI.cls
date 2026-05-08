@RestResource(urlMapping='/dms/booking/update/*')
global with sharing class DMSBookingUpdateAPI {

    /*
    =========================================
    REQUEST WRAPPER
    =========================================
    */
    global class BookingUpdateRequestWrapper {
        public String sfBookingId;
        public String bookingStatus;
    }

    /*
    =========================================
    RESPONSE WRAPPER
    =========================================
    */
    global class BookingUpdateResponseWrapper {
        public Boolean isSuccess;
        public List<String> errorList;
        public BookingUpdateData data;
    }

    global class BookingUpdateData {
        public String dmsBookingId;
        public String sfBookingId;
    }

    /*
    =========================================
    UPDATE BOOKING
    =========================================
    */
    @HttpPatch
    global static BookingUpdateResponseWrapper updateOrder() {

        BookingUpdateResponseWrapper response =
            new BookingUpdateResponseWrapper();

        response.isSuccess = false;
        response.errorList = new List<String>();

        try {

            BookingUpdateRequestWrapper req =
                (BookingUpdateRequestWrapper)
                JSON.deserialize(
                    RestContext.request.requestBody.toString(),
                    BookingUpdateRequestWrapper.class
                );

            if (String.isBlank(req.sfBookingId)) {
                throw new AuraHandledException('sfBookingId required');
            }

            Order ord = [
                SELECT Id, Status
                FROM Order
                WHERE Id = :req.sfBookingId
                LIMIT 1
            ];

            if (!String.isBlank(req.bookingStatus)) {
                ord.Status = req.bookingStatus;
            }

            update ord;

            response.isSuccess = true;
            response.data = new BookingUpdateData();

            response.data.dmsBookingId =
                RestContext.request.requestURI.substringAfterLast('/');

            response.data.sfBookingId = ord.Id;
        }
        catch (Exception e) {

            response.isSuccess = false;
            response.errorList.add(e.getMessage());
        }

        return response;
    }
}