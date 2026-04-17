@RestResource(urlMapping='/getVehicle/*')
global with sharing class FetchVehicleDetails {

    @HttpGet
    global static ResponseWrapper getVehicleByVIN() {
        
        RestRequest req = RestContext.request;
        RestResponse res = RestContext.response;
        
        ResponseWrapper response = new ResponseWrapper();
        
        try {
            // Get VIN / Chassis from query param
            String vinNumber = req.params.get('vin');
            
            if (String.isBlank(vinNumber)) {
                res.statusCode = 400;
                response.message = 'VIN / Chassis number is required';
                return response;
            }

            // Query Vehicle Object (update API name if different)
            List<Vehicle> vehicleList = [
                SELECT Id, Name, VehicleIdentificationNumber,
                       EngineNumber, CreatedDate,Phone__c
                FROM Vehicle
                WHERE VehicleIdentificationNumber = :vinNumber
                   OR VehicleIdentificationNumber = :vinNumber
                LIMIT 1
            ];

            if (vehicleList.isEmpty()) {
                res.statusCode = 404;
                response.message = 'No Vehicle found';
                return response;
            }

            response.status = 'SUCCESS';
            response.message = 'Vehicle fetched successfully';
            response.vehicle = vehicleList[0];

        } catch (Exception e) {
            res.statusCode = 500;
            response.status = 'ERROR';
            response.message = e.getMessage();
        }

        return response;
    }

    // Wrapper Class
    global class ResponseWrapper {
        public String status;
        public String message;
        public Vehicle vehicle;
    }
}