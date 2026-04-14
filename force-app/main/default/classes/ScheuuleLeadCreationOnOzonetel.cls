public class ScheuuleLeadCreationOnOzonetel implements Schedulable{
    
    private List<Id> leadIds;
    private Boolean sendAgain;

    public ScheuuleLeadCreationOnOzonetel(List<Id> leadIds,Boolean sendAgain) {
        this.leadIds = leadIds;
        this.sendAgain = sendAgain;
    }

    public void execute(SchedulableContext sc) {
        System.enqueueJob(new OzonetelLeadCreationQueueable(leadIds,sendAgain));
    }

}