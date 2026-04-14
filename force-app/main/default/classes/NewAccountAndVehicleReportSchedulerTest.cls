@IsTest(seeAllData=true)
public class NewAccountAndVehicleReportSchedulerTest {

    @IsTest
    static void testSchedulerExecution() {

        // 🔹 Ensure custom labels exist (just debug, cannot set in test)
        System.debug('Report Id Label: ' + System.Label.Account_Vehicle_Report_Id);
        System.debug('Recipients Label: ' + System.Label.Vehicle_Account_Report_Recipients);

        // 🔹 Schedule job for immediate execution
        String cronExp = '0 0 0 1 1 ? 2099';

        Test.startTest();

        System.schedule(
            'Test_NewAccountAndVehicleReportScheduler',
            cronExp,
            new NewAccountAndVehicleReportScheduler()
        );

        Test.stopTest();

        // 🔹 Verify job was scheduled
        CronTrigger ct = [
            SELECT Id, State, CronJobDetail.Name
            FROM CronTrigger
            WHERE CronJobDetail.Name = 'Test_NewAccountAndVehicleReportScheduler'
            LIMIT 1
        ];

        System.assertNotEquals(null, ct.Id);
        System.assertEquals('WAITING', ct.State);
    }
}