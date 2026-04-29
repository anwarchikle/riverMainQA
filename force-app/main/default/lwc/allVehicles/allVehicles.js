import { LightningElement, track } from 'lwc';
import getVehicles from '@salesforce/apex/AllVehiclesController.getVehicles';
import { NavigationMixin } from 'lightning/navigation';

export default class AllVehicles extends NavigationMixin(LightningElement) {

    @track vehicles = [];
    @track searchKey = '';
    @track accountType;

    pageSize = 100;
    lastCreatedDate = null;

    selectedFilter = 'all';

    filterOptions = [
        { label: 'All Vehicles', value: 'all' },
        { label: 'Sold Vehicles', value: 'sold' },
        { label: 'Unsold Vehicles', value: 'unsold' }
    ];

    connectedCallback() {
        this.loadData();
    }

    loadData() {
        debugger;
        getVehicles({
            pageSize: this.pageSize,
            lastCreatedDate: this.lastCreatedDate,
            searchKey: this.searchKey,
            filterType: this.selectedFilter
        })
        .then(result => {
            debugger;
            if (result.length > 0) {
                this.vehicles = [...this.vehicles, ...result];
                this.lastCreatedDate = result[result.length - 1].CreatedDate;

                if (!this.accountType && result[0].accountType) {
                    this.accountType = result[0].accountType;
                    this.setFilterOptions();
                }
            }
        })
        .catch(error => {
            console.error(error);
        });
    }

    handleSearchChange(event) {
        this.searchKey = event.target.value.toLowerCase();
        this.resetAndLoad();
    }

    handleFilterChange(event) {
        this.selectedFilter = event.detail.value;
        this.resetAndLoad();
    }

    resetAndLoad() {
        this.vehicles = [];
        this.lastCreatedDate = null;
        this.loadData();
    }

    nextPage() {
        this.loadData();
    }

    handleRowClick(event) {
        const recordId = event.currentTarget.dataset.id;

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: 'Vehicle',
                actionName: 'view'
            }
        });
    }

    setFilterOptions() {
        if (this.accountType === 'Service Center') {
            this.filterOptions = [
                { label: 'All Vehicles', value: 'all' }
            ];
            this.selectedFilter = 'all';
        }
    }
}