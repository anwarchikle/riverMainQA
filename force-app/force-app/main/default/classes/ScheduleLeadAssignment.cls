public class ScheduleLeadAssignment implements Schedulable{
    /* public void execute(SchedulableContext sc) {
 
        SobjectLoadAssignment.ExecuteLoadAssignment(1000);
        ScheduleLeadAssignment.scheduleNextRun();
    }

     public static void scheduleNextRun() {
        Datetime nextRunTime = System.now().addMinutes(30);
        String cronExp = nextRunTime.format('s m H d M \'?\' yyyy');
        System.schedule('QABatches_' + nextRunTime.getTime(), cronExp, new ScheduleLeadAssignment());
    }
    public static void scheduleJob() {
        scheduleNextRun();
    } */
    
    public void execute(SchedulableContext sc) {
        SobjectLoadAssignment.ExecuteLoadAssignment(1000);
    }
    
    public static void scheduleJobs() {
        System.schedule('QABatches_10AM','0 0 10 * * ?',new ScheduleLeadAssignment());

        System.schedule('QABatches_11AM','0 0 11 * * ?',new ScheduleLeadAssignment());
    }
    

  
}