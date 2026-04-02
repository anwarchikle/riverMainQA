@isTest
public class testComponentControllerTest {
	@isTest
    Public static void testCases(){
        
        Lead ledRec1 = new Lead();
        ledRec1.LastName = 'Anwar Chikle';
        ledRec1.Company = 'Test NA';
        ledRec1.PostalCode = '560068';
        ledRec1.Status = 'New';
        ledRec1.Threshold_Count__c = 6;
        ledRec1.Phone = '9035244424';
        ledRec1.Is_Order_Created__c = true;
        ledRec1.LeadSource='Bike Dekho';
        ledRec1.Dealer_Code__c='331001';
        insert ledRec1;        

        testComponentController.getLeadDetailsFromApex('9035244424');
        testComponentController.getLeadDetailsFromApex('9035244425');
        testComponentController.getLeadDetailsFromApex(null);
    }
}