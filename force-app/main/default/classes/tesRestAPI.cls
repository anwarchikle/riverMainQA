@RestResource(urlMapping='/update_statusI')
global class tesRestAPI {

    @HttpPost
    global static String updateStatus() {
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;

        try {
            // Read request body (if any)
            String requestBody = req.requestBody != null ? req.requestBody.toString() : null;

            // Example: Parse JSON if needed
            // Map<String, Object> data = (Map<String, Object>) JSON.deserializeUntyped(requestBody);

            // Perform your logic here
            // Example:
            // String status = (String) data.get('status');

            // Set success response
            res.statusCode = 200;
            return 'Status updated successfully';

        } catch (Exception e) {
            res.statusCode = 500;
            return 'Error: ' + e.getMessage();
        }
    }
}