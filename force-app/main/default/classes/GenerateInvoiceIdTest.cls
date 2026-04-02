@isTest
public class GenerateInvoiceIdTest {
    
    @isTest
    static void testGenerateInvoiceId_NormalCase() {
        
        String company = 'RM';
        String centre = 'BLR';
        String product = 'EV';
        String invoiceNumber = '123';
        
        Test.startTest();
        String result = GenerateInvoiceId.generateInvoiceId(company, centre, product, invoiceNumber);
        Test.stopTest();
    }
    
    @isTest
    static void testGenerateInvoiceId_LongInvoiceNumber() {
        
        String result = GenerateInvoiceId.generateInvoiceId('RM', 'BLR', 'EV', '123456789');
    }
    
    @isTest
    static void testGenerateInvoiceId_ExactSixDigits() {
        
        String result = GenerateInvoiceId.generateInvoiceId('RM', 'BLR', 'EV', '654321');
    }
    
    @isTest
    static void testGenerateInvoiceId_EmptyInvoiceNumber() {
        
        String result = GenerateInvoiceId.generateInvoiceId('RM', 'BLR', 'EV', '');
    }
}