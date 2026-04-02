@isTest
public class updateLeadToJunkAfter90DaysTest {
	@isTest
    public static void testMethod1(){
        System.enqueueJob(new updateLeadToJunkAfter90Days());
        updateLeadToJunkAfter90Days.mytest();
    }
}