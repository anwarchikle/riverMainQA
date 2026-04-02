global class bulkUpdateLeadToJunk implements Schedulable {
    global void execute(SchedulableContext SC) {
        System.enqueueJob(new updateLeadToJunkAfter90Days());
    }
}