trigger FeedbackResponseAnswerTrigger on Feedback_Response_Answers__c (before insert,after insert) {
    if(Trigger.isAfter && Trigger.isInsert){
        //AverageCalculator.processFeedback(Trigger.new);//added on 10/02/2026 by Aniket for getting back to square one
        //AverageCalculator.calculateAverage(Trigger.new);
        //AverageCalculator.concatenateAnswersOnParent(Trigger.new);
        
         AverageCalculator.processFeedback(Trigger.new);
    }

}