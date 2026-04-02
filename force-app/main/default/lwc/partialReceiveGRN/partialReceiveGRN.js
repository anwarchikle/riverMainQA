//import getAllClaimItems from '@salesforce/apex/clainAndShipmentItemController.getAllClaimItems';
import getAllClaimItemsApproved from '@salesforce/apex/clainAndShipmentItemController.getAllClaimItemsApproved';
import updateClaimItems from '@salesforce/apex/clainAndShipmentItemController.updateClaimItems';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { LightningElement, api, wire } from 'lwc';
import{ refreshApex } from '@salesforce/apex';

import modal from '@salesforce/resourceUrl/CustomModelCSS1';//added by Aniket on 07/01/2026 for Partial GRN
import { loadStyle } from 'lightning/platformResourceLoader';

import { getObjectInfo, getPicklistValues } from "lightning/uiObjectInfoApi";//added by Aniket on 07/01/2026 for Partial GRN
import CLAIMITEM_OBJECT from '@salesforce/schema/ClaimItem';//added by Aniket on 07/01/2026 for Partial GRN
//import STATUS_FIELD from '@salesforce/schema/ClaimItem.Status__c';//added by Aniket on 07/01/2026 for Partial GRN
export default class BatchReceiveGRN extends LightningElement {
    @api recordId;
    isLoading=false;
    refreshData=[];
    claimList=[];
    buttonVisibility=false;

    claimItemStatusPicklistValues = [];//added by Aniket on 07/01/2026 for Partial GRN
    //statusOptions = [];//added by Aniket on 07/01/2026 for Partial GRN
    claimItemRecordTypeId='';
    cqaComment='';//added by Aniket on 07/01/2026 for Partial GRN
    //added by Aniket on 07/01/2026
    @wire(getObjectInfo, { objectApiName: CLAIMITEM_OBJECT })
    results({ error, data }) {
        debugger;
        if (data) {
        this.claimItemRecordTypeId = data.defaultRecordTypeId;
        console.log('this.claimItemRecordTypeId==>',this.claimItemRecordTypeId);
        this.error = undefined;
        } else if (error) {
        console.log('Error to get Object Info is ===>',JSON.stringify(error));
        this.claimItemRecordTypeId = undefined;
        }
    }
    ///////////////////////////////
    //added by Aniket on 07/01/2026
    // @wire(getPicklistValues, { recordTypeId: "$claimItemRecordTypeId",fieldApiName: STATUS_FIELD })
    // results({ error, data }) {
    //     debugger;
    //     if (data) {
    //     this.claimItemStatusPicklistValues = data.values;
    //     console.log('this.claimItemStatusPicklistValues===>',this.claimItemStatusPicklistValues);

    //     //this.statusOptions = this.claimItemStatusPicklistValues.map(r=>{return {label:r,value:r}});
    //     this.error = undefined;
    //     } else if (error) {
    //     console.log('Error in fetching Status Picklist values ==>',JSON.stringify(error));
        
    //     }
    // }
    //upto here////////////////////
    get statusOptions(){

        return [
            
            {label:'Received',value:'Received'},
            {label:'Exempt',value:'Exempt'},
            {label:'On-Hold',value:'On-Hold'},
            {label:'Rejected',value:'Rejected'}
        ]

    }

    connectedCallback() {
            debugger;
        loadStyle(this, modal)
            .then(() => {
                console.log('Modal CSS loaded');
            })
            .catch(error => {
                console.error('CSS load failed', error);
            });
        }




    
    @wire(getAllClaimItemsApproved,{recordId:'$recordId'})
    wiredData(result){
        this.refreshData=result;
        debugger;
        if(result.data){
            console.log('this.claimItemRecordTypeId==>',this.claimItemRecordTypeId);
            console.log('Assalaiwalaikum Lyari======>',result.data);
            this.claimList=result.data.filter(item => item.Part__c != null && (item.GRN_Status__c == 'On-Hold' || item.GRN_Status__c == 'Rejected'));
            console.log('this.claimList========>',this.claimList);
            if (this.claimList?.[0]?.Claim?.Create_Batch__r?.Is_GRN_Received__c === true) {
            console.log(
                'Is_GRN_Received__c ===>',
                this.claimList[0].Claim.Create_Batch__r.Is_GRN_Received__c
            );
            this.buttonVisibility = true;//commented by Aniket on 16/01/2026
        }
            
            console.log('Claim List==>',result.data);
        }else if(result.error){
            console.log('Error===>',result.error);
        }

    }
    get inputDisable(){
        return this.claimList[0].Create_Batch__r.Is_GRN_Received__c === true;
    }
    
    handleQuantityChange(event){
        debugger;
        
        const dataId=event.target.dataset.id;
        const fieldName=event.target.dataset.field;
        let updatedQuantity=event.target.value;

        if (updatedQuantity === '') {
            updatedQuantity = 0;  
        } else {
            updatedQuantity = parseFloat(updatedQuantity);
        }
    
        
        if (isNaN(updatedQuantity)) {
            updatedQuantity = 0;  
        }
        

        this.claimList=this.claimList.map((item)=>{
            if(item.Id == dataId){
                return {...item,[fieldName]:updatedQuantity}
            }
            return item;  
        })
        console.log('updated Claim List==>',this.claimList);

    }
    handleStatusChange(event){

        
        const dataId=event.target.dataset.id;
        const fieldName=event.target.dataset.field;

        const inputField = this.template.querySelector(`lightning-combobox[data-id="${dataId}"]`);
        inputField.setCustomValidity(''); 
        inputField.reportValidity();

        
        let selectedStatus = event.detail.value;

        this.claimList = this.claimList.map(m=>{
            if(m.Id === dataId){
                return {...m,[fieldName]:selectedStatus}
            }
            return m;
        })
        console.log('Updated ClaimList ===>',this.claimList);

        console.log('Updated ClaimList ===>',JSON.stringify(this.claimList));
        
    }

     handleCommentChange(event){
          const dataId=event.target.dataset.id;
          const fieldName=event.target.dataset.field;

          const inputField = this.template.querySelector(`lightning-input[data-id="${dataId}"][data-field="CQA_Comment__c"]`);
          inputField.setCustomValidity(''); 
          inputField.reportValidity();

          let cqaComment=event.target.value;

          this.claimList = this.claimList.map(m=>{
            if(m.Id === dataId){
                return {...m,[fieldName]:cqaComment}
            }
            return m;
        })
        console.log('Updated ClaimList ===>',this.claimList);


     }



    inputValidation() {
        let isValid = true;
        this.claimList.forEach((ClaimItem, index) => {
            const inputField = this.template.querySelector(`lightning-input[data-id="${ClaimItem.Id}"]`);
            if (ClaimItem.Received_Quantity__c > ClaimItem.Quantity_Formula__c) {
                this.showToast('Warning', 'Received Quantity Cannot be greater than Shipped Quantity', 'warning');
                inputField.setCustomValidity('Received Quantity Cannot exceed Shipped Quantity');
                inputField.reportValidity();
                isValid = false;
            } else if (ClaimItem.Received_Quantity__c < 0) {
                this.showToast('Warning', 'Received Quantity Cannot be less than Zero/Blank', 'warning');
                inputField.setCustomValidity('Received Quantity Cannot be less than Zero/Blank');
                inputField.reportValidity();
                isValid = false;
            } else {
                inputField.setCustomValidity(''); 
                inputField.reportValidity();
            }
        });
        return isValid;
    }

    statusValidation(){
        debugger;
        let isValid = true;
        this.claimList.forEach((ClaimItem, index) => {
            const inputField = this.template.querySelector(`lightning-combobox[data-id="${ClaimItem.Id}"]`);
            if (ClaimItem.GRN_Status__c == '' || !ClaimItem.GRN_Status__c) {
                this.showToast('Warning', 'Status Selection is Mandatory', 'warning');
                inputField.setCustomValidity('Status Selection is Mandatory');
                inputField.reportValidity();
                isValid = false;
            } else {
                inputField.setCustomValidity(''); 
                inputField.reportValidity();
            }
        });
        return isValid;
    }
    
    commmentValidation(){
        debugger;
        let isValid = true;
        this.claimList.forEach((ClaimItem, index) => {


           const inputField = this.template.querySelector(`lightning-input[data-id="${ClaimItem.Id}"][data-field="CQA_Comment__c"]`);


            // const needsComment =
            // ClaimItem.GRN_Status__c === 'Exempt' ||
            // ClaimItem.GRN_Status__c === 'On-Hold';

            const needsComment =(ClaimItem.GRN_Status__c === 'Exempt' ||ClaimItem.GRN_Status__c === 'On-Hold') && ClaimItem.Exempt_Part__c == false;

        const commentEmpty =
            !ClaimItem.CQA_Comment__c ||
            ClaimItem.CQA_Comment__c.trim() === '';

        if (needsComment && commentEmpty) {
            this.showToast('Warning', 'Please add comment', 'warning');

            if (inputField) {
                inputField.setCustomValidity('Comment is required');
                inputField.reportValidity();
            }

            isValid = false;
        } else if (inputField) {
            inputField.setCustomValidity('');
            inputField.reportValidity();
        }
    });

    return isValid;
    }
    
    handleSubmit(){

        debugger;
        if (!this.inputValidation()) {
            return; 
        }
        if(!this.statusValidation()){
            return;
        }
        if(!this.commmentValidation()){
            return;
        }
    
        
            this.isLoading=true;
            updateClaimItems({claimList:this.claimList,recordId:this.recordId})
            .then(result=>{
                this.showToast('Success','GRN has been received successfully','success');
                setTimeout(()=>{
                    
                    this.isLoading=false;
                    window.location.href = `/lightning/r/Create_Batch__c/${this.recordId}/view`;
                    this.handleExit();
                },2000);
                
            })
            .catch(error=>{
                this.showToast('Failure','Something went wrong!!!','error');
                this.handleExit();
            })
            .finally(()=>{
                refreshApex(this.wiredData);
            })     

    }
    handleExit(){
        this.dispatchEvent(new CloseActionScreenEvent());
    }
    showToast(Title,Message,Variant){
        this.dispatchEvent(
            new ShowToastEvent({
                title:Title,
                message:Message,
                variant:Variant
            })
        )
    }

    
}