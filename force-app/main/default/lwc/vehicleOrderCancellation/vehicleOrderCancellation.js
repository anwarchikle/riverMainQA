import { LightningElement } from 'lwc';
import Id from '@salesforce/user/Id';
import checkIfDMSUser from '@salesforce/apex/VehicleOrderCancellationController.checkIfDMSUser';
import cancelTheOrder from '@salesforce/apex/VehicleOrderCancellationController.cancelTheOrder';
import approvalForOrderCancellation from '@salesforce/apex/VehicleOrderCancellationController.approvalForOrderCancellation';
import { CloseActionScreenEvent } from "lightning/actions";
import {ShowToastEvent} from 'lightning/platformShowToastEvent';

export default class VehicleOrderCancellation extends LightningElement {

    userId = Id ;
    isDMS = false;
    recordId='';
    isLoading = false;
    eligibleStatus=false;
    needsApprovalStatus=false;

    firstScreenForApproval = true;
    secondScreenForApproval = false;

    firstScreenForDirectCancel=true;
    secondScreenForDirectCancel=false;

    reason='';

    connectedCallback(){
        debugger;
        this.extractRecordIdFromUrl();
        this.checkIfDMSUser();
        
    }

    checkIfDMSUser(){
        debugger;
        checkIfDMSUser({ userId: this.userId,orderId:this.recordId })
        .then(result=>{
            console.log('Result==>',result);
            if(result.isDMSUser == true){
              this.isDMS = true;
              if (
                result.currentOrderStatus == 'Draft' ||
                result.currentOrderStatus == 'Activated' ||
                result.currentOrderStatus == 'Processing' ||
                result.currentOrderStatus == 'Payment Pending' ||
                result.currentOrderStatus == 'Allotment in Process' ||
                result.currentOrderStatus == 'Pre Invoice'
            ) {
                this.eligibleStatus = true;
            }
            else if (result.currentOrderStatus == 'RTO Registration') {
                this.eligibleStatus = true;
                this.needsApprovalStatus = true;
            }
            else {
                this.eligibleStatus = false;
            }

            }
            
        })
        .catch(error=>{
            console.log('Error Occured and Error Is===>',JSON.stringify(error));
        })
    }

    extractRecordIdFromUrl() {
       let url = window.location.href;
        console.log('url==>',url);

        
        let lightningMatch = url.match(/\/lightning\/r\/Order\/([^\/]+)\/view/);
        let siteMatch = url.match(/\/s\/order\/([^\/]+)/);
        if (lightningMatch) {
            this.recordId = lightningMatch[1];
            console.log('this.recordId==>',this.recordId);
            
        }else if (siteMatch) {
            this.recordId = siteMatch[1];
        }
    }

    handleCancelOrderDirect(){
        debugger;
        
        if(!this.validateCancellationReason()){
            return; 
        }

        this.isLoading=true;
          cancelTheOrder({recordId:this.recordId,reason:this.reason})
          .then(result=>{
            if(result=='SUCCESS'){

                this.showToast('Success','Order has Been Cancelled','success');

                setTimeout(()=>{
                  this.closeScreen();
                  window.location.href=`/${this.recordId}`;
                },2400);
                
            }else{
                this.showToast('Error','Some Error Occured','error');
                this.closeScreen();
            }
          })
          .catch(error=>{
                console.log('Error is==>',JSON.stringify(error));
                this.showToast('Error',JSON.stringify(error),'error');
                this.closeScreen();
          })

    }
    navigateToSecondScreen(){
        this.firstScreenForApproval=false;
        this.secondScreenForApproval=true;
    }
    goToSecondScreenForDirect(){
        this.firstScreenForDirectCancel=false;
        this.secondScreenForDirectCancel=true;
    }
    reasonForCancellation(event){
        this.reason = event.target.value;
        console.log('Reason==>',this.reason);
        const inputBox = this.template.querySelector(`lightning-input[data-id="cancelReason"]`);
        inputBox.setCustomValidity(''); 
        inputBox.reportValidity();

    }
    handleApprovalToASM(){
        debugger;
        console.log('Button was clicked');
        if(!this.validateCancellationReason()){
            return; 
        }
        debugger;
        this.isLoading=true;
        approvalForOrderCancellation({reason:this.reason,orderId:this.recordId})
        .then(result=>{
            if(result == 'SUCCESS'){
              this.showToast('Success','Order has Been Sent for Approval','success');
           
                setTimeout(()=>{
                    this.isLoading=false;
                  this.closeScreen();
                  window.location.href=`/${this.recordId}`;
                },2400);
            }
        })
        .catch(error=>{
            console.log('Error Is==>',JSON.stringify(error));
        })

    }
    handleCloseScreen(){
        this.closeScreen();
    }
    closeScreen(){
        this.dispatchEvent(new CloseActionScreenEvent());
    }
    showToast(Title,Message,Variant){
        this.dispatchEvent(new ShowToastEvent({title:Title,message:Message,variant:Variant}));
    }
    validateCancellationReason(){
        debugger;
        let isValid=true;
        const inputBox = this.template.querySelector(`lightning-input[data-id="cancelReason"]`);
        if(this.reason.trim() ==''){
            inputBox.setCustomValidity('Reason is mandatory');
            inputBox.reportValidity();
            isValid=false;
        }else{
            inputBox.setCustomValidity(''); 
            inputBox.reportValidity();
        }
        
        return isValid;
    }
    get eligibleAndNotApproval(){
        return this.eligibleStatus && !this.needsApprovalStatus;
    }
    get eligibleOnlyApproval(){
        return this.eligibleStatus && this.needsApprovalStatus;
    }
    get notEligible(){
        return !this.eligibleStatus;
    }
    

   
}