global class ScheduleLeadReportOneTimeBatch implements Schedulable {

    global void execute(SchedulableContext sc) {
        Database.executeBatch(new LeadReportOneTimeBatch('DAILY'),200);
    }
}