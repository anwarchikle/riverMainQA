import getAllClaimItemsApproved from '@salesforce/apex/clainAndShipmentItemController.getAllClaimItemsApproved';
import updateClaimItems from '@salesforce/apex/clainAndShipmentItemController.updateClaimItems';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { getObjectInfo, getPicklistValues } from "lightning/uiObjectInfoApi";
import CLAIMITEM_OBJECT from '@salesforce/schema/ClaimItem';
import STATUS_FIELD from '@salesforce/schema/ClaimItem.Status__c';
import modal from "@salesforce/resourceUrl/custommodalcss";
import { loadStyle } from "lightning/platformResourceLoader";

export default class BatchReceiveGRN extends LightningElement {
    @api recordId;
    isLoading = false;
    refreshData = [];
    claimList = [];
    buttonVisibility = true;

    // Pagination properties
    currentPage = 1;
    pageSize = 1; // Default page size
    totalRecords = 0;
    paginatedClaimList = [];

    // Page size options
    pageSizeOptions = [
        { label: '25 per page', value: '25' },
        { label: '50 per page', value: '50' },
        { label: '100 per page', value: '100' },
        { label: '200 per page', value: '200' }
    ];

    claimItemStatusPicklistValues = [];
    claimItemRecordTypeId = '';
    cqaComment = '';

    connectedCallback() {
        loadStyle(this, modal);
    }

    @wire(getObjectInfo, { objectApiName: CLAIMITEM_OBJECT })
    results({ error, data }) {
        debugger;
        if (data) {
            this.claimItemRecordTypeId = data.defaultRecordTypeId;
            console.log('this.claimItemRecordTypeId==>', this.claimItemRecordTypeId);
            this.error = undefined;
        } else if (error) {
            console.log('Error to get Object Info is ===>', JSON.stringify(error));
            this.claimItemRecordTypeId = undefined;
        }
    }

    @wire(getPicklistValues, { recordTypeId: "$claimItemRecordTypeId", fieldApiName: STATUS_FIELD })
    results({ error, data }) {

        if (data) {
            this.claimItemStatusPicklistValues = data.values;
            console.log('this.claimItemStatusPicklistValues===>', this.claimItemStatusPicklistValues);
            this.error = undefined;
        } else if (error) {
            console.log('Error in fetching Status Picklist values ==>', JSON.stringify(error));
        }
    }

    get statusOptions() {
        return [
            { label: 'Approved', value: 'Approved' },
            { label: 'Received', value: 'Received' },
            { label: 'Exempt', value: 'Exempt' },
            { label: 'On-Hold', value: 'On-Hold' }
        ];
    }

    @wire(getAllClaimItemsApproved, { recordId: '$recordId' })
    wiredData(result) {
        debugger;
        this.refreshData = result;
        if (result.data) {
            console.log('Assalaiwalaikum Lyari======>', result.data);
            this.claimList = result.data //.filter(item => item.Part__c != null);
            this.totalRecords = this.claimList.length;

            // Update paginated data
            this.updatePaginatedData();

            if (this.claimList?.[0]?.Claim?.Create_Batch__r?.Is_GRN_Received__c === true) {
                console.log(
                    'Is_GRN_Received__c ===>',
                    this.claimList[0].Claim.Create_Batch__r.Is_GRN_Received__c
                );
                this.buttonVisibility = false;
            }
            console.log('Claim List==>', result.data);
        } else if (result.error) {
            console.log('Error===>', result.error);
        }
    }

    // Pagination getters
    get totalPages() {
        return Math.ceil(this.totalRecords / this.pageSize);
    }

    get startRecord() {
        return (this.currentPage - 1) * this.pageSize + 1;
    }

    get endRecord() {
        const end = this.currentPage * this.pageSize;
        return end > this.totalRecords ? this.totalRecords : end;
    }

    get isFirstPage() {
        return this.currentPage === 1;
    }

    get isLastPage() {
        return this.currentPage === this.totalPages || this.totalPages === 0;
    }

    // Pagination methods
    updatePaginatedData() {
        debugger;
        const startIndex = (this.currentPage - 1) * this.pageSize;
        const endIndex = startIndex + this.pageSize;
        this.paginatedClaimList = this.claimList.slice(startIndex, endIndex);
    }

    nextPage() {
        if (this.currentPage < this.totalPages) {
            this.currentPage++;
            this.updatePaginatedData();
            // Scroll to top of table
            this.scrollToTable();
        }
    }

    previousPage() {
        if (this.currentPage > 1) {
            this.currentPage--;
            this.updatePaginatedData();
            this.scrollToTable();
        }
    }

    goToFirstPage() {
        this.currentPage = 1;
        this.updatePaginatedData();
        this.scrollToTable();
    }

    goToLastPage() {
        this.currentPage = this.totalPages;
        this.updatePaginatedData();
        this.scrollToTable();
    }

    handlePageSizeChange(event) {
        debugger;
        this.pageSize = parseInt(event.detail.value, 10);
        this.currentPage = 1; // Reset to first page when changing page size
        this.updatePaginatedData();
    }

    scrollToTable() {
        // Scroll to the top of the table for better UX
        const tableContainer = this.template.querySelector('.table-container');
        if (tableContainer) {
            tableContainer.scrollIntoView({ behavior: 'smooth' });
        }
    }

    get inputDisable() {
        return this.claimList[0].Create_Batch__r.Is_GRN_Received__c === true;
    }

    handleQuantityChange(event) {
        debugger;
        const dataId = event.target.dataset.id;
        const fieldName = event.target.dataset.field;
        let updatedQuantity = event.target.value;

        if (updatedQuantity === '') {
            updatedQuantity = 0;
        } else {
            updatedQuantity = parseFloat(updatedQuantity);
        }

        if (isNaN(updatedQuantity)) {
            updatedQuantity = 0;
        }

        // Update in the full claimList
        this.claimList = this.claimList.map((item) => {
            if (item.Id == dataId) {
                return { ...item, [fieldName]: updatedQuantity };
            }
            return item;
        });

        // Also update in paginated list for immediate UI update
        this.paginatedClaimList = this.paginatedClaimList.map((item) => {
            if (item.Id == dataId) {
                return { ...item, [fieldName]: updatedQuantity };
            }
            return item;
        });

        console.log('updated Claim List==>', this.claimList);
    }

    handleStatusChange(event) {
        debugger;
        const dataId = event.target.dataset.id;
        const fieldName = event.target.dataset.field;
        const inputField = this.template.querySelector(`lightning-combobox[data-id="${dataId}"]`);
        inputField.setCustomValidity('');
        inputField.reportValidity();

        let selectedStatus = event.detail.value;

        // Update in the full claimList
        this.claimList = this.claimList.map(m => {
            if (m.Id === dataId) {
                return { ...m, [fieldName]: selectedStatus };
            }
            return m;
        });

        // Also update in paginated list for immediate UI update
        this.paginatedClaimList = this.paginatedClaimList.map(m => {
            if (m.Id === dataId) {
                return { ...m, [fieldName]: selectedStatus };
            }
            return m;
        });

        console.log('Updated ClaimList ===>', this.claimList);
    }

    handleCommentChange(event) {
        debugger;
        const dataId = event.target.dataset.id;
        const fieldName = event.target.dataset.field;
        const inputField = this.template.querySelector(`lightning-input[data-id="${dataId}"][data-field="CQA_Comment__c"]`);
        inputField.setCustomValidity('');
        inputField.reportValidity();

        let cqaComment = event.target.value;

        // Update in the full claimList
        this.claimList = this.claimList.map(m => {
            if (m.Id === dataId) {
                return { ...m, [fieldName]: cqaComment };
            }
            return m;
        });

        // Also update in paginated list for immediate UI update
        this.paginatedClaimList = this.paginatedClaimList.map(m => {
            if (m.Id === dataId) {
                return { ...m, [fieldName]: cqaComment };
            }
            return m;
        });

        console.log('Updated ClaimList ===>', this.claimList);
    }

    inputValidation() {
        debugger;
        let isValid = true;
        // Validate all records, not just paginated ones
        this.claimList.forEach((ClaimItem) => {
            const inputField = this.template.querySelector(`lightning-input[data-id="${ClaimItem.Id}"]`);
            if (inputField && ClaimItem.Received_Quantity__c > ClaimItem.Quantity_Formula__c) {
                this.showToast('Warning', 'Received Quantity Cannot be greater than Shipped Quantity', 'warning');
                inputField.setCustomValidity('Received Quantity Cannot exceed Shipped Quantity');
                inputField.reportValidity();
                isValid = false;
            } else if (inputField && ClaimItem.Received_Quantity__c < 0) {
                this.showToast('Warning', 'Received Quantity Cannot be less than Zero/Blank', 'warning');
                inputField.setCustomValidity('Received Quantity Cannot be less than Zero/Blank');
                inputField.reportValidity();
                isValid = false;
            } else if (inputField) {
                inputField.setCustomValidity('');
                inputField.reportValidity();
            }
        });
        return isValid;
    }

    statusValidation() {
        let isValid = true;
        // Validate all records, not just paginated ones
        this.claimList.forEach((ClaimItem) => {
            const inputField = this.template.querySelector(`lightning-combobox[data-id="${ClaimItem.Id}"]`);
            if (inputField && (ClaimItem.GRN_Status__c == '' || !ClaimItem.GRN_Status__c)) {
                this.showToast('Warning', 'Status Selection is Mandatory', 'warning');
                inputField.setCustomValidity('Status Selection is Mandatory');
                inputField.reportValidity();
                isValid = false;
            } else if (inputField) {
                inputField.setCustomValidity('');
                inputField.reportValidity();
            }
        });
        return isValid;
    }

    commmentValidation() {
        let isValid = true;
        // Validate all records, not just paginated ones
        this.claimList.forEach((ClaimItem) => {
            const inputField = this.template.querySelector(`lightning-input[data-id="${ClaimItem.Id}"][data-field="CQA_Comment__c"]`);
            const needsComment =
                ClaimItem.GRN_Status__c === 'Exempt' ||
                ClaimItem.GRN_Status__c === 'On-Hold';
            const commentEmpty =
                !ClaimItem.CQA_Comment__c ||
                ClaimItem.CQA_Comment__c.trim() === '';

            if (inputField && needsComment && commentEmpty) {
                this.showToast('Warning', 'Please add comment', 'warning');
                inputField.setCustomValidity('Comment is required');
                inputField.reportValidity();
                isValid = false;
            } else if (inputField) {
                inputField.setCustomValidity('');
                inputField.reportValidity();
            }
        });
        return isValid;
    }

    handleSubmit() {
        debugger;
        if (!this.inputValidation()) {
            return;
        }
        if (!this.statusValidation()) {
            return;
        }
        if (!this.commmentValidation()) {
            return;
        }

        this.isLoading = true;
        updateClaimItems({ claimList: this.claimList, recordId: this.recordId })
            .then(result => {
                this.showToast('Success', 'GRN has been received successfully', 'success');
                setTimeout(() => {
                    this.isLoading = false;
                    window.location.href = `/lightning/r/Create_Batch__c/${this.recordId}/view`;
                    this.handleExit();
                }, 2000);
            })
            .catch(error => {
                this.showToast('Failure', 'Something went wrong!!!', 'error');
                this.handleExit();
            })
            .finally(() => {
                refreshApex(this.refreshData);
            })
    }

    handleExit() {
        debugger;
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showToast(Title, Message, Variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title: Title,
                message: Message,
                variant: Variant
            })
        )
    }
}