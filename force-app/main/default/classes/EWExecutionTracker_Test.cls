@IsTest
public class EWExecutionTracker_Test {
  @IsTest
    static void testProcessedOrderIdsSet() {

        // Assert initial state
        System.assertNotEquals(null, EWExecutionTracker.processedOrderIds,
            'processedOrderIds should be initialized');

        // Create a fake Id (Order Id prefix = 801)
        Id fakeOrderId = '801000000000001AAA';

        // Add Id to the set
        EWExecutionTracker.processedOrderIds.add(fakeOrderId);

        // Assert that Id was added
        System.assertEquals(
            true,
            EWExecutionTracker.processedOrderIds.contains(fakeOrderId),
            'processedOrderIds should contain the added Order Id'
        );

        // Clear the set
        EWExecutionTracker.processedOrderIds.clear();

        // Assert cleared
        System.assertEquals(
            0,
            EWExecutionTracker.processedOrderIds.size(),
            'processedOrderIds should be empty after clear'
        );
    }
}