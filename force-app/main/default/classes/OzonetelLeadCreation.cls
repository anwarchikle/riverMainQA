public class OzonetelLeadCreation {
    public static void processLeadsForOzonetel(List<Lead> newList){
        try{
            List<Id> leadIds = new List<Id>();
            Set<String> setOfPincodes = new Set<String>();
            
            for(Lead l : newList){
                if(l.PostalCode != null){
                    setOfPincodes.add(l.PostalCode);
                }
            }
            
            system.debug('setOfPincodes------>' + setOfPincodes);
            
            Set<String> validPincodes = new Set<String>();
            for(Pin_Code__c pc : [SELECT Area_Pincode__c FROM Pin_Code__c WHERE Area_Pincode__c IN :setOfPincodes]){
                system.debug('Pc------>' + pc);
                validPincodes.add(pc.Area_Pincode__c);
            }
            
            for(Lead l : newList){
                system.debug('newList------>' + newList);
                if(validPincodes.contains(l.PostalCode)){
                    system.debug('l------>' + l);
                    leadIds.add(l.Id);    
                }
            }
            
            if (!leadIds.isEmpty()) {
                Datetime dt = Datetime.now().addMinutes(1);
                
                String cron = String.format('{0} {1} {2} {3} {4} ? {5}',
                                            new String[]{
                                                String.valueOf(dt.second()),
                                                    String.valueOf(dt.minute()),
                                                    String.valueOf(dt.hour()),
                                                    String.valueOf(dt.day()),
                                                    String.valueOf(dt.month()),
                                                    String.valueOf(dt.year())
                                                    }
                                           );
                
                ScheuuleLeadCreationOnOzonetel job = new ScheuuleLeadCreationOnOzonetel(leadIds,false);
                
                System.schedule('Schedule_LeadCreationOnOzonetel_' + Datetime.now().getTime(),cron,job);
            }
            
        }catch(Exception e){
            System.debug('Error Occured===>'+e.getMessage());
            System.debug('Error Line Number Is===>'+e.getLineNumber());
        }
    }
}