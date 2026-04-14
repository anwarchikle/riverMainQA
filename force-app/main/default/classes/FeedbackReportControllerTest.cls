@IsTest
public class FeedbackReportControllerTest {
    @IsTest
    static void coverAllTheMethods(){
        Id pricebookId = Test.getStandardPricebookId();
        Pricebook2 standardPricebook = new Pricebook2(
            Id = pricebookId,
            IsActive = true
        );
        update standardPricebook;

        WorkOrder testWorkOrder = new WorkOrder(
            Status = 'New',
            Subject = 'Test Work Order',
            Odometer_Reading__c= 120,
            Pricebook2Id = standardPricebook.Id
        );
        insert testWorkOrder;
        
        Feedback_Response__c f = new Feedback_Response__c(Response_Status__c='Submitted',Form_URL__c='https://river.com/Feedbackform/PostServiceFeedback?id=o3456',Job_Card__c=testWorkOrder.Id,Name_Of_Form__c='PSF');
        insert f; 
        
        Feedback_Response_Answers__c ans = new Feedback_Response_Answers__c(Answer__c='5',Question__c='Test',Feedback_Response__c=f.Id);
        insert ans;
        
        List<Map<String,Object>> listOfAnswers = new List<Map<String,Object>>();
        Map<String,Object> answer = new Map<String,Object>();
        answer.put('Name','Test');
        listOfAnswers.add(answer);
        
        Test.startTest();
        FeedbackReportController.getFeedbackReport();
        FeedbackReportController.getFeedbackReportFiltered('Month', 'March','2025-11-23', '2025-11-29');
        
        FeedbackReportController.getFeedbackReportCSV(listOfAnswers);
        Test.stopTest();
        
        
        
        
        

    }

}