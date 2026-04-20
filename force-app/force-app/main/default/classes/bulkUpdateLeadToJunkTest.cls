@isTest
public class bulkUpdateLeadToJunkTest {
    @isTest
    public static void testMethod1(){
        bulkUpdateLeadToJunk cleanOpptys = new bulkUpdateLeadToJunk();
        String sch = '0 0 12 ? * FRI' ;
        String jobID = System.schedule('Clean closed opportunities', sch, cleanOpptys);
    }
}