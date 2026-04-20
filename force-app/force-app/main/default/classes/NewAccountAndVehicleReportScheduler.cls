global class NewAccountAndVehicleReportScheduler implements Schedulable{
     global void execute(SchedulableContext sc) {
         
         Database.executeBatch(new CompletedTestDriveBatch(),200);//Added by Aniket on 16/02/2026
         Database.executeBatch(new TestDriveCompletionReportPerDealer(),200);//Added by Aniket on 19/02/2026

    }

}