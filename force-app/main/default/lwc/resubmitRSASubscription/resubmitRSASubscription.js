import { LightningElement,api,track,wire } from 'lwc';
import getCurrentOrderReference from '@salesforce/apex/resubmitRSASubscriptionController.getCurrentOrderReference';
import createSubscriptionFromLWC from '@salesforce/apex/resubmitRSASubscriptionController.createSubscriptionFromLWC';
import { CurrentPageReference } from 'lightning/navigation';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
export default class ResubmitRSASubscription extends LightningElement {

    @api recordId;
    @track authorizesUser = true;
    @track showButtons = false;
    showSpinner = false;


        @wire(CurrentPageReference)
        getCurrentPageReference(pageRef) {
        if (pageRef) {
            console.log('PageRef =>', JSON.stringify(pageRef));

            this.recordId =
                pageRef?.attributes?.recordId ||
                pageRef?.state?.recordId ||
                pageRef?.state?.c__recordId ||
                this.extractFromUrl();

            if (this.recordId) {
                this.getCurrentOrderData(); // ✅ Call here instead
            }

            console.log('Final RecordId =>', this.recordId);
        }
        }

        extractFromUrl() {
        const path = window.location.pathname;
        const match = path.match(/\/([a-zA-Z0-9]{15,18})(\/|$)/);
        return match ? match[1] : null;
        }


    connectedCallback(){
        debugger;
        //this.getCurrentOrderData();
    }

    getCurrentOrderData(){
        debugger;
        getCurrentOrderReference({orderId:this.recordId})
        .then(result=>{
            console.log('result===>',result);
            console.log('result.currentProfileName===>',result.currentProfileName);

            const allowedProfiles = ['System Administrator', 'Sales Manager (Partner)'];
            this.authorizesUser = allowedProfiles.includes(result.currentProfileName);
            

            const alloedStages = ['Pending','Failed']
            this.showButtons = alloedStages.includes(result.orderRsaStatus);
            

        })
       .catch(error=>{
        console.log('Error Occured ===> ',error.body.message);
       })
    }
    handleResubmit(){
        this.showSpinner = true;
         createSubscriptionFromLWC({orderId:this.recordId})
         .then(result=>{
            console.log('result===>',result);
            if(result == 'SUCCESS'){
                debugger;
               this.showSpinner = false;
               this.showToast('Success','RSA Subscription was created Successfully','success');
               this.dispatchEvent(new CloseActionScreenEvent());
            }else{
                this.showToast('Failure','Something went wrong','error');
                this.dispatchEvent(new CloseActionScreenEvent());
                console.log('Result===>',result);
            }
         })
         .catch(error=>{
            this.showToast('Failure',error,'error');
            this.dispatchEvent(new CloseActionScreenEvent());
         })
    }


    showToast(title,message,variant){
        this.dispatchEvent(
                            new ShowToastEvent({
                                title: title,
                                message: message,
                                variant: variant
                            })
                        );
    }

}