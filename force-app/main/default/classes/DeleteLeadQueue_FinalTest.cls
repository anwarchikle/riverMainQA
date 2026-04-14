@isTest
public class DeleteLeadQueue_FinalTest {
	@isTest
    public static void testMethod1(){
        Set<Id> leadsToDeleteIds = new Set<Id>();
        System.enqueueJob(new DeleteLeadQueue_Final(leadsToDeleteIds));
        DeleteLeadQueue_Final.mytest();
    }
}