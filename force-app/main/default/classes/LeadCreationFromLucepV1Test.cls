@IsTest
public class LeadCreationFromLucepV1Test {
    @isTest
    static void coverMethods(){
           
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestBody = Blob.valueOf('{' +
                            '"FullName":"Aniket Evening Test",' +
                            '"Email":"vimashree.a.n@lucep.com",' +
                            '"Phone":"9916958569",' +
                            '"PostalCode":"413201",' +
                            '"InstoreTestdrive":true,' +
                            '"verified":true,' +
                            '"source":"Lucep",' +
                            '"followUp":false,' +
                            '"startDateTimeStr":"2025-12-31 15:17:03",' +
                            '"DealerCode":"LeadCreationFromLucepV1",' +
                            '"utm_source":null,' +
                            '"channel":"email",' +
                            '"Attempt":"1",' +
                            '"Status":"qualified"' +
                        '}');
        
        RestContext.request = req;
        RestContext.response = res;

        
        Test.startTest();
        LeadCreationFromLucepV1.LeadFromLucep();
        LeadCreationFromLucepV1.mytest();
        Test.stopTest();
        
        
    }
     @isTest
    static void coverErrorMethods1(){
          
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestBody = Blob.valueOf('{' +
                            '"FullName":"Aniket Evening Test",' +
                            '"Email":"vimashree.a.n@lucep.com",' +
                            '"Phone":"9916958569",' +
                            '"PostalCode":"413201",' +
                            '"InstoreTestdrive":true,' +
                            '"verified":true,' +
                            '"followUp":false,' +
                            '"startDateTimeStr":"2025-12-31 15:17:03",' +
                            '"DealerCode":"LeadCreationFromLucepV1",' +
                            '"utm_source":null,' +
                            '"channel":"email",' +
                            '"Attempt":"1",' +
                            '"Status":"qualified"' +
                        '}');
        
        RestContext.request = req;
        RestContext.response = res;

        
        Test.startTest();
        LeadCreationFromLucepV1.LeadFromLucep();
        LeadCreationFromLucepV1.mytest();
        Test.stopTest();
        
        
    }
    @isTest
    static void coverMethods2(){
        
        Lead l = new Lead(LastName='Test',Company='N/A',Email='test@eaxmple.com',Phone='9916958569',PostalCode='413201');
        insert l;
           
        RestRequest req = new RestRequest();
        RestResponse res = new RestResponse();
        req.requestBody = Blob.valueOf('{' +
                            '"FullName":"Aniket Evening Test",' +
                            '"Email":"vimashree.a.n@lucep.com",' +
                            '"Phone":"9916958569",' +
                            '"PostalCode":"413201",' +
                            '"InstoreTestdrive":true,' +
                            '"verified":true,' +
                            '"source":"Lucep",' +
                            '"followUp":false,' +
                            '"startDateTimeStr":"2025-12-31 15:17:03",' +
                            '"DealerCode":"LeadCreationFromLucepV1",' +
                            '"utm_source":null,' +
                            '"channel":"email",' +
                            '"Attempt":"1",' +
                            '"Status":"qualified"' +
                        '}');
        
        RestContext.request = req;
        RestContext.response = res;

        
        Test.startTest();
        LeadCreationFromLucepV1.LeadFromLucep();
        LeadCreationFromLucepV1.mytest();
        Test.stopTest();
        
        
    }

}