/**
* @File Name : testComponentController.cls
* @Description :
* @Author :
* @Last Modified By :
* @Last Modified On : December 17, 2025
* @Modification Log :
*==============================================================================
* Ver | Date | Author | Modification
*==============================================================================
* 1.0 | December 17, 2025 |   | Initial Version
**/

public without sharing class testComponentController {
	@AuraEnabled
	public static string getLeadDetailsFromApex(String mobileNummber){
		try{
			set<String> setOfMobileNumber = new set<String>();
            setOfMobileNumber.add(mobileNummber);
			if(!setOfMobileNumber.isEmpty()){
				List<Lead> ledList = [Select Id,Phone,Repeat_Lead_Within_90_Days__c,Duplicate_Sources__c,CreatedDate,ownerId from Lead where phone IN: setOfMobileNumber Order BY CreatedDate DESC LIMIT 1 ];
				if(!ledList.isEmpty()){
					Lead leadToUpdate = ledList[0];
					Integer daysDifference = leadToUpdate.CreatedDate.date().daysBetween(Date.today());
					if(daysDifference <= 90){
						leadToUpdate.Repeat_Lead_Within_90_Days__c = true;  
						leadToUpdate.Duplicate_Sources__c += ' ' + 'Walk-In';  
						leadToUpdate.ownerId = userInfo.getUserId() ;  
						update leadToUpdate;
						return leadToUpdate.Id;
					}else{
						return 'create New Lead';
					}
				}else{
					return 'create New Lead';
				}
			}else{
				return 'create New Lead';
			}

		}catch(exception e){
			System.debug('error message =====>' + e.getMessage() + ' at line number =====>'  + e.getLineNumber());
			return null;
		}
	}
}