@isTest
public class ScheuuleLeadCreationOnOzonetelTest {

    @isTest
    static void testSchedulableExecution() {

        Lead l = new Lead(
            LastName = 'Test Lead',
            Company = 'Test Company'
        );
        insert l;

        Test.startTest();

        ScheuuleLeadCreationOnOzonetel sched =
            new ScheuuleLeadCreationOnOzonetel(
                new List<Id>{l.Id},
                true
            );

        String cronExp = '0 0 0 1 1 ? 2099';
        System.schedule('Test Job', cronExp, sched);

        Test.stopTest();
    }

    @isTest
    static void testDirectExecuteMethod() {

        Lead l = new Lead(
            LastName = 'Direct Execute Lead',
            Company = 'Test Company'
        );
        insert l;

        Test.startTest();

        ScheuuleLeadCreationOnOzonetel sched =
            new ScheuuleLeadCreationOnOzonetel(
                new List<Id>{l.Id},
                false
            );

        sched.execute(null);

        Test.stopTest();
    }
}