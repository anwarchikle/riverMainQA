public class AverageCalculator {

    public static void processFeedback(List<Feedback_Response_Answers__c> newList) {

        try {
            if (newList == null || newList.isEmpty()) return;

            /* -----------------------------------
               STEP 1: Collect Parent Ids
            ----------------------------------- */
            Set<Id> parentIds = new Set<Id>();
            for (Feedback_Response_Answers__c fr : newList) {
                if (fr.Feedback_Response__c != null) {
                    parentIds.add(fr.Feedback_Response__c);
                }
            }
            if (parentIds.isEmpty()) return;

            /* -----------------------------------
               STEP 2: Fetch Parent Records
            ----------------------------------- */
            Map<Id, Feedback_Response__c> parentMap = new Map<Id, Feedback_Response__c>(
                [SELECT Id,
                        Response_Status__c,
                        Name_Of_Form__c,
                        Form_Name__c,
                        Answers_For_Post_7_Day_Service__c
                 FROM Feedback_Response__c
                 WHERE Id IN :parentIds]
            );

            /* -----------------------------------
               STEP 3: Group Answers by Parent
            ----------------------------------- */
            Map<Id, List<Feedback_Response_Answers__c>> answersByParent =
                new Map<Id, List<Feedback_Response_Answers__c>>();

            for (Feedback_Response_Answers__c ans : [
                SELECT Id, Feedback_Response__c, Question__c, Answer__c
                FROM Feedback_Response_Answers__c
                WHERE Feedback_Response__c IN :parentIds
            ]) {
                if (!answersByParent.containsKey(ans.Feedback_Response__c)) {
                    answersByParent.put(ans.Feedback_Response__c, new List<Feedback_Response_Answers__c>());
                }
                answersByParent.get(ans.Feedback_Response__c).add(ans);
            }

            /* -----------------------------------
               STEP 4: Calculate Average + Concatenate
            ----------------------------------- */
            List<Feedback_Response__c> parentsToUpdate = new List<Feedback_Response__c>();

            for (Id parentId : answersByParent.keySet()) {

                Feedback_Response__c parent = parentMap.get(parentId);
                if (parent == null) continue;

                Decimal total = 0;
                Integer count = 0;

                String concatenatedText = '';
                Integer qCount = 1;

                for (Feedback_Response_Answers__c child : answersByParent.get(parentId)) {

                    if (String.isBlank(child.Answer__c)) continue;

                    /* ---- Average Logic ---- */
                    Decimal val;
                    if (child.Answer__c.equalsIgnoreCase('Yes')) {
                        val = 5;
                    } else if (child.Answer__c.equalsIgnoreCase('No')) {
                        val = 1;
                    } else if (!child.Answer__c.equalsIgnoreCase('No') || !child.Answer__c.equalsIgnoreCase('Yes')) {
                        val = Decimal.valueOf(child.Answer__c);
                    } else {
                        val = null;
                    }

                    if (val != null) {
                        total += val;
                        count++;
                    }

                    /* ---- Concatenation Logic ---- */
                    if (
                        String.isNotBlank(child.Question__c) &&
                        String.isNotBlank(child.Answer__c)
                    ) {
                        concatenatedText += qCount + ') '
                            + child.Question__c + ' = '
                            + child.Answer__c + '\n';
                        qCount++;
                    }
                }

                Feedback_Response__c frUpdate = new Feedback_Response__c(Id = parentId);

                /* ---- Apply Average (only when valid) ---- */
                if (
                    count > 0 &&
                    parent.Response_Status__c == 'Submitted' &&
                    parent.Name_Of_Form__c == 'PSF'
                ) {
                    frUpdate.Rating__c = total.divide(count, 2);
                }

                /* ---- Apply Concatenation (only when valid) ---- */
                if (
                    parent.Name_Of_Form__c == 'PSF' &&
                    parent.Form_Name__c != 'Service Feedback' &&
                    String.isNotBlank(concatenatedText)
                ) {
                    frUpdate.Answers_For_Post_7_Day_Service__c = concatenatedText.trim();
                }

                parentsToUpdate.add(frUpdate);
            }

            /* -----------------------------------
               STEP 5: Single DML
            ----------------------------------- */
            if (!parentsToUpdate.isEmpty()) {
                update parentsToUpdate;
                System.debug('Updated Feedback Responses ==> ' + parentsToUpdate);
            }

        } catch (Exception e) {
            System.debug('AverageCalculator Error ==> ' + e.getMessage());
            System.debug('Line Number ==> ' + e.getLineNumber());
        }
    }
}