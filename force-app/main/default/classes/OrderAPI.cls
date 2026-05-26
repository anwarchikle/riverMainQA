@RestResource(urlMapping='/ManageOrder')
global with sharing class OrderAPI {
    
    @HttpPost
    global static void createStandardOrder() {
        
        Set<String> orderPicklistValues = new Set<String>(); 
        List<OpportunityLineItem> oppItems = new List<OpportunityLineItem>();
        List<String> productSkuIds = new List<String>();
        
        Map<String, Id> mapSkuToProdId = new Map<String, Id>();
        Map<Id, Product2> mapIdToProduct = new Map<Id, Product2>();
        Map<String, Object> response = new Map<String, Object>();
        Map<Id, Double> mapProdIdToPrice = new Map<Id, Double>();
        Map<Id, Id> mapProdIdToPEntryId = new Map<Id, Id>();
        
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json');
        RestRequest req = RestContext.request;
        String requestBody = req.requestBody.toString();
        Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(requestBody);
        
        Map<String, Object> billing_address = (Map<String, Object>) requestMap.get('billing_address') != null ? (Map<String, Object>) requestMap.get('billing_address') : null;
        Map<String, Object> shipping_address = (Map<String, Object>) requestMap.get('shipping_address') != null ? (Map<String, Object>) requestMap.get('shipping_address') : null;
        Map<String, Object> PaymentDetails = (Map<String, Object>) requestMap.get('payment_info') != null ? (Map<String, Object>) requestMap.get('payment_info') : null;
        Map<String, Object> payGwyInfo = new Map<String, Object>();
        if (PaymentDetails != null) payGwyInfo = (Map<String, Object>) PaymentDetails.get('pay_gwy_info') != null ? (Map<String, Object>) PaymentDetails.get('pay_gwy_info') : null;
        Map<String, Object> loanDetails = (Map<String, Object>) requestMap.get('loan_info') != null ? (Map<String, Object>) requestMap.get('loan_info') : null;
        Map<String, Object> insuranceDetails = (Map<String, Object>) requestMap.get('insurance_info') != null ? (Map<String, Object>) requestMap.get('insurance_info') : null;
        Map<String, Object> subsidyDetails = (Map<String, Object>) requestMap.get('subsidy_info') != null ? (Map<String, Object>) requestMap.get('subsidy_info') : null;
        Map<String, Object> offerDetails = (Map<String, Object>) requestMap.get('offer_info') != null ? (Map<String, Object>) requestMap.get('offer_info') : null;
        Map<String, Object> warrantyDetails = (Map<String, Object>) requestMap.get('warranty_info') != null ? (Map<String, Object>) requestMap.get('warranty_info') : null;
        
        List<Object> OrderProducts = (List<Object>) requestMap.get('products') != null ? (List<Object>) requestMap.get('products') : null;
        
        Opportunity opp;
        Savepoint sp = Database.setSavepoint();
        
        try {
            String customerAccountId = (String) requestMap.get('crm_account_id');
            
            Map<Id, Account> customerAccNameMap = new Map<Id, Account>([SELECT Name FROM Account WHERE Id = :customerAccountId]);
            
            if (requestMap.get('seller_code') == null || (String)requestMap.get('seller_code') == '') {
                throw new CustomException('Required field missing: seller_code');
            }
            
            List<Account> customer = new List<Account>();
            List<Account> seller = new List<Account>();
            
            List<Account> sellerAndCustomer = [SELECT Id, Type, Center_Code__c FROM Account
                                               WHERE (Center_Code__c = : (String)requestMap.get('seller_code') AND (Type = 'Dealer' OR Type = 'COCO Store'))
                                               OR Id = : (String)requestMap.get('crm_account_id')];
            for (Account acc : sellerAndCustomer) {
                if (acc.Id == (String)requestMap.get('crm_account_id')) {
                    customer.add(acc);
                } else if (acc.Center_Code__c == (String)requestMap.get('seller_code') && (acc.Type == 'Dealer' || acc.Type == 'COCO Store')) {
                    seller.add(acc);
                }
            }
            
            if (seller.isEmpty()) {
                throw new CustomException('Dealer not found! Please check the seller_code');
            }
            if (customer.isEmpty()) {
                throw new CustomException('Customer account not found! Please check the crm_account_id');
            }
            if (String.isBlank(customerAccountId)) {
                throw new CustomException('Required field missing: crm_account_id');
            }
            if (!requestMap.containsKey('city')) {
                throw new CustomException('Required field missing: city');
            }
            
            if (OrderProducts != null && !OrderProducts.isEmpty()) {
                for (Object product : OrderProducts) {
                    Map<String, Object> prodMap = (Map<String, Object>) product;
                    productSkuIds.add((String) prodMap.get('product_sku_id'));
                }
            }
            
            String cityIdentifier = (String)requestMap.get('city');
            String postalCode = billing_address != null ? (String)billing_address.get('pincode') : null;
            if (String.isBlank(postalCode)) {
                throw new CustomException('Pincode is required in billing_address');
            }
            
            List<Pin_Code__c> pinCodes = [SELECT City__c FROM Pin_Code__c WHERE Area_Pincode__c = :postalCode];
            Set<Id> cityIdsFromPin = new Set<Id>();
            for (Pin_Code__c pc : pinCodes) {
                if (pc.City__c != null) cityIdsFromPin.add(pc.City__c);
            }
            
            List<City__c> cities = [SELECT Id, Price_Book__c, City_Masking_Name__c, Price_Book__r.IsActive 
                                    FROM City__c 
                                    WHERE Id IN :cityIdsFromPin];
            
            if (cities.isEmpty()) {
                throw new CustomException('City not found with identifier: ' + cityIdentifier);
            } else if (cities[0].Price_Book__c == null) {
                throw new CustomException('No Price Book is associated with the selected city.');
            } else if (!cities[0].Price_Book__r.IsActive) {
                throw new CustomException('The Price Book associated with the selected city is not active.');
            }
            
            Pricebook2 pricebook;
            if (!Test.isRunningTest()) {
                pricebook = [SELECT Id FROM Pricebook2 WHERE Id = :cities[0].Price_Book__c];
            } else {
                pricebook = [SELECT Id FROM Pricebook2 LIMIT 1];
            }
            
            // Populate product/price maps
            if (!productSkuIds.isEmpty()) {
                populateProductAndPriceMaps(productSkuIds, pricebook.Id, mapIdToProduct, mapSkuToProdId, mapProdIdToPrice, mapProdIdToPEntryId);
            }
            
            // ---------- OPPORTUNITY HANDLING ----------
            List<Opportunity> existingOpps = [SELECT Id, StageName, Order__c FROM Opportunity WHERE AccountId = :customerAccountId ORDER BY CreatedDate DESC LIMIT 1];
            
            if (existingOpps.isEmpty()) {
                // No existing opportunity – create new one with stage 'New'
                opp = new Opportunity(
                    Name = customerAccNameMap.get(customerAccountId).Name,
                    AccountId = customerAccountId,
                    StageName = 'New',
                    LeadSource = 'Online',
                    Lead_Secondary_Source__c = 'River Website',
                    PreferredSeller__c  = seller[0].Id,
                    CloseDate = System.today().addDays(30),
                    ForecastCategoryName = 'Pipeline'
                );
                insert opp;
            } else {
                opp = existingOpps[0];
                if (opp.StageName == 'Closed Won') {
                    // Already closed – create a fresh opportunity (stage New)
                    opp = new Opportunity(
                        Name = customerAccNameMap.get(customerAccountId).Name,
                        AccountId = customerAccountId,
                        StageName = 'New',
                        LeadSource = 'Online',
                        PreferredSeller__c  = seller[0].Id,
                        Lead_Secondary_Source__c = 'River Website',
                        CloseDate = System.today().addDays(30),
                        ForecastCategoryName = 'Pipeline'
                    );
                    insert opp;
                } else {
                    // Reuse existing open opportunity – clear its line items
                    delete [SELECT Id FROM OpportunityLineItem WHERE OpportunityId = :opp.Id];
                }
            }
            
            // At this point opp is guaranteed to be in stage 'New' (or any stage except Closed Won)
            
            // ---------- CREATE OPPORTUNITY LINE ITEMS ----------
            if (OrderProducts != null && !OrderProducts.isEmpty()) {
                for (Object product : OrderProducts) {
                    Map<String, Object> productmap = (Map<String, Object>) product;
                    Id productId = mapSkuToProdId.get((String) productmap.get('product_sku_id'));
                    if (productId == null) {
                        throw new CustomException('Product is not available with SKU ' + (String) productmap.get('product_sku_id'));
                    }
                    if (mapProdIdToPEntryId.get(productId) == null) {
                        throw new CustomException('Price is not defined for the product with SKU ' + (String) productmap.get('product_sku_id'));
                    }
                    
                    OpportunityLineItem oppItem = new OpportunityLineItem(
                        OpportunityId = opp.Id,
                        PricebookEntryId = mapProdIdToPEntryId.get(productId),
                        Product2Id = productId,
                        Quantity = (Integer) productmap.get('product_qty'),
                        UnitPrice = mapProdIdToPrice.get(productId),
                        Order_Item_Id__c = (String) productmap.get('order_item_id'),
                        Offer_Amount__c = (String) productmap.get('offer_amount') != null ? (String) productmap.get('offer_amount') : '0',
                        Offer_Description__c = (String) productmap.get('offer_description') != null ? (String) productmap.get('offer_description') : ''
                    );
                    oppItems.add(oppItem);
                }
                if (!oppItems.isEmpty()) insert oppItems;
            }
            
            // ---------- CREATE ORDER, ORDER ITEMS, PAYMENT, ORDER PAYMENT ----------
            // Validate payment type picklist before creating Order Payment
            Set<String> paymentTypePicklistValues = new Set<String>();
            List<Schema.PicklistEntry> paymentPicklistValues = Order_Payment__c.Type__c.getDescribe().getPicklistValues();
            for (Schema.PicklistEntry pl : paymentPicklistValues) {
                paymentTypePicklistValues.add(pl.getValue());
            }
            String paymentType = PaymentDetails != null ? (String) PaymentDetails.get('payment_type') : null;
            if (String.isBlank(paymentType)) {
                throw new CustomException('Required field missing: payment_type');
            }
            if (!paymentTypePicklistValues.contains(paymentType)) {
                String availableValues = String.join(new List<String>(paymentTypePicklistValues), ', ');
                throw new CustomException('Unsupported payment_type. Allowed: ' + availableValues);
            }
            
            Id orderId = createOrderAndRelatedRecords(
                requestMap, opp.Id, seller[0].Id, pricebook.Id, cities[0].Id,
                mapSkuToProdId, mapProdIdToPEntryId, mapProdIdToPrice,
                OrderProducts, billing_address, shipping_address,
                PaymentDetails, payGwyInfo, paymentType   // <-- Fixed: removed extra opp.Id
            );
            
            // Link Opportunity to Order
            opp.Order__c = orderId;
            
            // ---------- CLOSE OPPORTUNITY AS CLOSED WON (commented as per requirement) ----------
            opp.StageName = 'Closed Won';
            update opp;
            
            // ---------- RESPONSE ----------
            response.put('status', 'Success');
            response.put('message', 'Order created and Opportunity closed as Closed Won');
            response.put('order_id', orderId);
            response.put('opportunity_id', opp.Id);
            res.statusCode = 200;
            res.responseBody = Blob.valueOf(JSON.serialize(response));
            
            createLogRecord('Order Creation', requestMap, 'Success', response);
            
        } catch (Exception e) {
            System.debug('Error Occurred: ' + e.getMessage() + ' at line ' + e.getLineNumber());
            Database.rollback(sp);
            if (res != null) {
                handleException(res, e, 'Order Creation', requestMap);
            }
        }
    }
    
    /****************************************************************************************************************************************/
    
    @HttpPatch
    global static void updateStandardOrder() {
        List<OrderItem> orderItems = new List<OrderItem>();
        Map<String, Id> mapSkuToProdId = new Map<String, Id>();
        Map<Id, Product2> mapIdToProduct = new Map<Id, Product2>();
        Map<String, Object> response = new Map<String, Object>();
        Map<Id, Double> mapProdIdToPrice = new Map<Id, Double>();
        Map<Id, Id> mapProdIdToPEntryId = new Map<Id, Id>();
        List<String> productSkuIds = new List<String>();
        Set<String> orderPicklistValues = new Set<String>();
        
        RestResponse res = RestContext.response;
        res.addHeader('Content-Type', 'application/json');
        
        RestRequest req = RestContext.request;
        String requestBody = req.requestBody.toString();
        Map<String, Object> requestMap = (Map<String, Object>) JSON.deserializeUntyped(requestBody);
        
        Map<String, Object> billing_address = (Map<String, Object>) requestMap.get('billing_address') != null ? (Map<String, Object>) requestMap.get('billing_address') : null;
        Map<String, Object> shipping_address = (Map<String, Object>) requestMap.get('shipping_address') != null ? (Map<String, Object>) requestMap.get('shipping_address') : null;
        List<Object> OrderProducts = (List<Object>) requestMap.get('products') != null ? (List<Object>) requestMap.get('products') : null;
        
        Savepoint sp = Database.setSavepoint();
        
        try {
            List<Order> existingOrders = [SELECT Id, AccountId, Website_Order_Id__c, Description, Notify_By_SMS__c, Notify_By_Email__c, BillingStreet, BillingCity, BillingState, BillingPostalCode, Is_Integration__c,
                                          BillingCountry, ShippingStreet, ShippingCity, ShippingState, ShippingPostalCode, ShippingCountry FROM Order WHERE Website_Order_Id__c = : (String) requestMap.get('order_id') AND AccountId = : (String) requestMap.get('crm_account_id') LIMIT 1];
            
            if (existingOrders.isEmpty()) {
                throw new CustomException('Sorry! Order is not available with Order Id: ' + (String) requestMap.get('order_id') + ' and Account Id: ' + (String) requestMap.get('crm_account_id'));
            }
            
            Order existingOrder = existingOrders[0];
            
            Order standardOrder = new Order(
                Id = existingOrder.Id,
                Description = (String) requestMap.get('delivery_timeline_description') != null ? (String) requestMap.get('delivery_timeline_description') : '',
                Notify_By_SMS__c = (Boolean) requestMap.get('notify_by_sms') != null ? (Boolean) requestMap.get('notify_by_sms') : false,
                Notify_By_Email__c = (Boolean) requestMap.get('notify_by_email') != null ? (Boolean) requestMap.get('notify_by_email') : false
            );
            
            if (billing_address != null) {
                standardOrder.BillingStreet = ((String) billing_address.get('address_1') != null ? (String) billing_address.get('address_1') : '') + ' ' + ((String) billing_address.get('address_2') != null ? (String) billing_address.get('address_2') : '');
                standardOrder.BillingCity = (String) billing_address.get('city') != null ? (String) billing_address.get('city') : '';
                standardOrder.BillingState = (String) billing_address.get('state') != null ? (String) billing_address.get('state') : '';
                standardOrder.BillingPostalCode = (String) billing_address.get('pincode') != null ? (String) billing_address.get('pincode') : '';
                standardOrder.BillingCountry = billing_address.get('country') != null ? (String) billing_address.get('country') : 'India';
            }
            
            if (shipping_address != null) {
                standardOrder.ShippingStreet = ((String) shipping_address.get('address_1') != null ? (String) shipping_address.get('address_1') : '') + ' ' + ((String) shipping_address.get('address_2') != null ? (String) shipping_address.get('address_2') : '');
                standardOrder.ShippingCity = (String) shipping_address.get('city') != null ? (String) shipping_address.get('city') : '';
                standardOrder.ShippingState = (String) shipping_address.get('state') != null ? (String) shipping_address.get('state') : '';
                standardOrder.ShippingPostalCode = (String) shipping_address.get('pincode') != null ? (String) shipping_address.get('pincode') : '';
                standardOrder.ShippingCountry = shipping_address.get('country') != null ? (String) shipping_address.get('country') : 'India';
            }
            
            // Validate order status picklist
            List<Schema.PicklistEntry> picklistValues = Order.Status.getDescribe().getPicklistValues();
            for (Schema.PicklistEntry picklistValue : picklistValues) {
                orderPicklistValues.add(picklistValue.getValue());
            }
            
            if (requestMap.get('order_status') != null) {
                if (!orderPicklistValues.contains((String) requestMap.get('order_status'))) {
                    String availableValues = String.join(new List<String>(orderPicklistValues), ', ');
                    throw new CustomException('Sorry! Unsupported value for Order Status. Please choose one of the following: ' + availableValues + '.');
                } else {
                    standardOrder.Status = (String) requestMap.get('order_status');
                }
            }
            
            standardOrder.Is_Integration__c = !existingOrder.Is_Integration__c;
            standardOrder = addOrderDetails(requestMap, standardOrder);
            
            try {
                update standardOrder;
            } catch (Exception e) {
                throw new CustomException('Error while updating Order: ' + e.getMessage());
            }
            
            // Update Order Items
            List<OrderItem> Items = [SELECT Id, Status__c, Order_Item_Id__c, OrderId FROM OrderItem WHERE OrderId = : existingOrder.Id];
            Map<String, OrderItem> mapExtIdToItem = new Map<String, OrderItem>();
            for (OrderItem item : Items) {
                mapExtIdToItem.put(item.Id, item);
            }
            
            if (OrderProducts != null) {
                for (Object product : OrderProducts) {
                    Map<String, Object> productmap = (Map<String, Object>) product;
                    String itemId = (String) productmap.get('order_item_id');
                    if (mapExtIdToItem.get(itemId) == null) {
                        throw new CustomException('Order product is not present with the specified Id: ' + itemId);
                    } else {
                        OrderItem orderItem = new OrderItem(
                            Id = mapExtIdToItem.get(itemId).Id,
                            Status__c = (String) productmap.get('product_order_status')
                        );
                        if (!orderItems.contains(orderItem)) orderItems.add(orderItem);
                    }
                }
            }
            
            Database.update(orderItems, false);
            
            response.put('status', 'Success');
            response.put('order_id', standardOrder.Id);
            res.statusCode = 200;
            res.responseBody = Blob.valueOf(JSON.serialize(response));
            
            createLogRecord('Order Update', requestMap, 'Success', response);
            
        } catch (Exception e) {
            System.debug('Error while updating order: ' + e);
            Database.rollback(sp);
            if (res != null) {
                handleException(res, e, 'Order Update', requestMap);
            }
        }
    }
    
    /*********************************************************************************************************************************************/
    
    // Helper method to create a log record
    private static void createLogRecord(String integrationType, Map<String, Object> request, String status, Map<String, Object> response) {
        Integration_log__c logObj = new Integration_log__c();
        logObj.Integration_Type__c = integrationType;
        logObj.Request_Payload__c = JSON.serializePretty(request);
        logObj.Response_Payload__c = JSON.serializePretty(response);
        logObj.Status__c = status;
        insert logObj;
    }
    
    /*************************************************************************************************************************************************/
    
    // Helper method to handle exceptions and create error log records
    private static void handleException(RestResponse res, Exception e, String integrationType, Map<String, Object> requestMap) {
        if (res != null) {
            Map<String, Object> response = new Map<String, Object>();
            response.put('status', 'Error');
            response.put('message', e.getMessage());
            res.statusCode = 500;
            res.responseBody = Blob.valueOf(JSON.serialize(response));
            createLogRecord(integrationType, requestMap, 'Failed', response);
        }
    }
    
    /***************************************************************************************************************************************************/
    
    // Helper method to populate product and price maps
    private static void populateProductAndPriceMaps(List<String> skuIds, Id pricebookId,
                                                    Map<Id, Product2> mapIdToProduct,
                                                    Map<String, Id> mapSkuToProdId,
                                                    Map<Id, Double> mapProdIdToPrice,
                                                    Map<Id, Id> mapProdIdToPEntryId) {
        if (skuIds == null || skuIds.isEmpty()) return;
        
        for (Product2 prod : [SELECT Id, Name, StockKeepingUnit FROM Product2 WHERE StockKeepingUnit IN :skuIds]) {
            mapIdToProduct.put(prod.Id, prod);
            if (prod.StockKeepingUnit != null) {
                mapSkuToProdId.put(prod.StockKeepingUnit, prod.Id);
            }
        }
        
        if (!mapIdToProduct.keySet().isEmpty()) {
            for (PricebookEntry pre : [SELECT Id, Product2Id, PriceBook2Id, UnitPrice FROM PricebookEntry WHERE Product2Id IN :mapIdToProduct.keySet() AND PriceBook2Id = :pricebookId]) {
                mapProdIdToPrice.put(pre.Product2Id, pre.UnitPrice);
                mapProdIdToPEntryId.put(pre.Product2Id, pre.Id);
            }
        }
    }
    
    /***************************************************************************************************************************************************/
    
    // Core method to create Order, Order Items, Payment, Order Payment
    private static Id createOrderAndRelatedRecords(Map<String, Object> requestMap,
                                                    Id opportunityId,
                                                    Id sellerId,
                                                    Id pricebookId,
                                                    Id cityId,
                                                    Map<String, Id> mapSkuToProdId,
                                                    Map<Id, Id> mapProdIdToPEntryId,
                                                    Map<Id, Double> mapProdIdToPrice,
                                                    List<Object> orderProducts,
                                                    Map<String, Object> billing_address,
                                                    Map<String, Object> shipping_address,
                                                    Map<String, Object> paymentDetails,
                                                    Map<String, Object> payGwyInfo,
                                                    String paymentType) {
        
        // 1. Create Order
        Order standardOrder = new Order(
            OpportunityId = opportunityId,   // <-- Fixed: use opportunityId, not opp.Id
            RecordTypeId = SObjectType.Order.getRecordTypeInfosByDeveloperName().get('Vehicle').getRecordTypeId(),
            AccountId = (String) requestMap.get('crm_account_id'),
            Dealer__c = sellerId,
            Website_Order_Id__c = (String) requestMap.get('order_id'),
            EffectiveDate = Date.today(),
            Status = (String) requestMap.get('order_status') != null ? (String) requestMap.get('order_status') : 'Activated',
            Description = (String) requestMap.get('delivery_timeline_description'),
            Pricebook2Id = pricebookId,
            Notify_By_SMS__c = (Boolean) requestMap.get('notify_by_sms') != null ? (Boolean) requestMap.get('notify_by_sms') : false,
            Notify_By_Email__c = (Boolean) requestMap.get('notify_by_email') != null ? (Boolean) requestMap.get('notify_by_email') : false,
            BillingStreet = buildAddressString(billing_address, 'address_1', 'address_2'),
            BillingCity = billing_address != null ? (String) billing_address.get('city') : '',
            BillingState = billing_address != null ? (String) billing_address.get('state') : '',
            BillingPostalCode = billing_address != null ? (String) billing_address.get('pincode') : '',
            BillingCountry = billing_address != null && billing_address.get('country') != null ? (String) billing_address.get('country') : 'India',
            ShippingStreet = buildAddressString(shipping_address, 'address_1', 'address_2'),
            ShippingCity = shipping_address != null ? (String) shipping_address.get('city') : '',
            ShippingState = shipping_address != null ? (String) shipping_address.get('state') : '',
            ShippingPostalCode = shipping_address != null ? (String) shipping_address.get('pincode') : '',
            ShippingCountry = shipping_address != null && shipping_address.get('country') != null ? (String) shipping_address.get('country') : 'India',
            City__c = cityId
        );
        
        // Validate order status picklist
        Set<String> orderPicklistValues = new Set<String>();
        for (Schema.PicklistEntry pl : Order.Status.getDescribe().getPicklistValues()) {
            orderPicklistValues.add(pl.getValue());
        }
        if (String.isNotBlank(standardOrder.Status) && !orderPicklistValues.contains(standardOrder.Status)) {
            String available = String.join(new List<String>(orderPicklistValues), ', ');
            throw new CustomException('Unsupported Order Status: ' + standardOrder.Status + '. Allowed: ' + available);
        }
        
        insert standardOrder;
        
        // 2. Create Order Items
        List<OrderItem> orderItems = new List<OrderItem>();
        if (orderProducts != null && !orderProducts.isEmpty()) {
            for (Object product : orderProducts) {
                Map<String, Object> prodMap = (Map<String, Object>) product;
                Id productId = mapSkuToProdId.get((String) prodMap.get('product_sku_id'));
                if (productId == null) {
                    throw new CustomException('Product SKU not found: ' + (String) prodMap.get('product_sku_id'));
                }
                OrderItem oi = new OrderItem(
                    OrderId = standardOrder.Id,
                    PricebookEntryId = mapProdIdToPEntryId.get(productId),
                    Product2Id = productId,
                    Quantity = (Integer) prodMap.get('product_qty'),
                    UnitPrice = mapProdIdToPrice.get(productId),
                    Order_Item_Id__c = (String) prodMap.get('order_item_id'),
                    Status__c = (String) prodMap.get('product_order_status'),
                    Offer_Amount__c = prodMap.get('offer_amount') != null ? (Double) prodMap.get('offer_amount') : 0,
                    Offer_Description__c = (String) prodMap.get('offer_description')
                );
                orderItems.add(oi);
            }
            insert orderItems;
        }
        
        // 3. Create Payment
        Payment__c newPayment = new Payment__c();
        newPayment.Amount__c = paymentDetails != null && paymentDetails.get('payment_amount') != null ? (Decimal) paymentDetails.get('payment_amount') : 0;
        newPayment.Bank_Reference_Number__c = payGwyInfo != null ? (String) payGwyInfo.get('bank_ref_no') : '';
        newPayment.Card_Name__c = payGwyInfo != null ? (String) payGwyInfo.get('card_name') : '';
        newPayment.Mode_Of_Payment__c = payGwyInfo != null ? (String) payGwyInfo.get('payment_mode') : '';
        newPayment.Tracking_Id__c = payGwyInfo != null ? (String) payGwyInfo.get('tracking_id') : '';
        newPayment.Payment_Status__c = payGwyInfo != null ? (String) payGwyInfo.get('status') : '';
        newPayment.Description__c = payGwyInfo != null ? (String) payGwyInfo.get('failure_message') : '';
        newPayment.Transaction_Id__c = paymentDetails != null && paymentDetails.get('payment_id') != null ? (String) paymentDetails.get('payment_id') : '';
        newPayment.Enquiry__c = opportunityId;
        insert newPayment;
        
        // 4. Create Order Payment
        Order_Payment__c orderPayment = new Order_Payment__c(
            Order__c = standardOrder.Id,
            Payments__c = newPayment.Id,
            Type__c = paymentType
        );
        insert orderPayment;
        
        // 5. Add additional details (loan, insurance, subsidy, offers, warranty) to Order
        standardOrder = addOrderDetails(requestMap, standardOrder);
        update standardOrder;
        
        return standardOrder.Id;
    }
    
    /***************************************************************************************************************************************************/
    
    // Helper to build street from address components
    private static String buildAddressString(Map<String, Object> address, String key1, String key2) {
        if (address == null) return '';
        String part1 = (String) address.get(key1);
        String part2 = (String) address.get(key2);
        return (part1 != null ? part1 : '') + ' ' + (part2 != null ? part2 : '');
    }
    
    /***************************************************************************************************************************************************/
    
    public static Order addOrderDetails(Map<String, Object> requestMap, Order standardOrder) {
        Map<String, Object> loanDetails = (Map<String, Object>) requestMap.get('loan_info');
        Map<String, Object> insuranceDetails = (Map<String, Object>) requestMap.get('insurance_info');
        Map<String, Object> subsidyDetails = (Map<String, Object>) requestMap.get('subsidy_info');
        Map<String, Object> offerDetails = (Map<String, Object>) requestMap.get('offer_info');
        Map<String, Object> warrantyDetails = (Map<String, Object>) requestMap.get('warranty_info');
        
        // Loan Info
        if (loanDetails != null && loanDetails.get('finance_code') != null) {
            List<Finance__c> finance = [SELECT Id FROM Finance__c WHERE Finance_Code__c = :(String) loanDetails.get('finance_code') LIMIT 1];
            if (finance.isEmpty()) throw new CustomException('No Finance provider record found');
            standardOrder.Finance__c = finance[0].Id;
            standardOrder.Financed_Amount__c = loanDetails.get('amount') != null ? (Double) loanDetails.get('amount') : 0;
            standardOrder.Tenure__c = loanDetails.get('tenure') != null ? (Double) loanDetails.get('tenure') : 0;
            standardOrder.Tenure_Type__c = (String) loanDetails.get('tenure_type') != null ? (String) loanDetails.get('tenure_type') : 'Year';
            standardOrder.Approval_Status__c = true;
            standardOrder.Loan_Start_Date__c = System.today();
            standardOrder.EMI_Amount__c = loanDetails.get('emi_amount') != null ? (Double) loanDetails.get('emi_amount') : 0;
        }
        
        // Insurance Info
        if (insuranceDetails != null && insuranceDetails.get('insurer_code') != null) {
            List<Insurance__c> insurance = [SELECT Id FROM Insurance__c WHERE Insurer_Code__c = :(String) insuranceDetails.get('insurer_code') LIMIT 1];
            if (insurance.isEmpty()) throw new CustomException('No Insurance provider record found');
            standardOrder.Insurance__c = insurance[0].Id;
            standardOrder.Insurance_Amount__c = insuranceDetails.get('amount') != null ? (Double) insuranceDetails.get('amount') : 0;
        }
        
        // Subsidy Info
        if (subsidyDetails != null && subsidyDetails.get('eligible_for_subsidy') != null && (Boolean) subsidyDetails.get('eligible_for_subsidy') != false) {
            List<Subsidy__c> subsidies = [SELECT Id FROM Subsidy__c WHERE Subsidy_Code__c = :(String) subsidyDetails.get('subsidy_code') LIMIT 1];
            if (subsidies.isEmpty()) throw new CustomException('No Subsidy details found');
            standardOrder.Subsidy__c = subsidies[0].Id;
            standardOrder.Subsidy_Amount__c = subsidyDetails.get('amount') != null ? (Double) subsidyDetails.get('amount') : 0;
            standardOrder.Eligible_For_Subsidy__c = (Boolean) subsidyDetails.get('eligible_for_subsidy');
        }
        
        // Offers Info
        if (offerDetails != null && offerDetails.get('offer_amount') != null) {
            standardOrder.Offers_Amount__c = (Double) offerDetails.get('offer_amount');
            standardOrder.Offer_description__c = (String) offerDetails.get('offer_description');
        }
        
        // Warranty Info
        if (warrantyDetails != null && warrantyDetails.get('warranty_amount') != null) {
            standardOrder.Warranty_Amount__c = (Double) warrantyDetails.get('warranty_amount');
            standardOrder.Extended_Warranty__c = warrantyDetails.get('is_extended') != null ? (Boolean) warrantyDetails.get('is_extended') : false;
        }
        
        return standardOrder;
    }
    
    /***************************************************************************************************************************************************/
    
    public class CustomException extends Exception {}
}