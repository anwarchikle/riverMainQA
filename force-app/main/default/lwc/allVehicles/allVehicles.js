import { LightningElement, track } from 'lwc';
import getVehicles from '@salesforce/apex/AllVehiclesController.getVehicles';
import { NavigationMixin } from 'lightning/navigation';

export default class AllVehicles extends NavigationMixin(LightningElement) {

    @track allVehicles = [];
    @track vehicles = [];
    @track filteredVehicles = [];

    pageSize = 10;
    pageNumber = 1;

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
        getVehicles()
            .then(result => {
                this.allVehicles = result || [];
                this.applyFilter();
            })
            .catch(error => {
                console.error(error);
            });
    }

    handleFilterChange(event) {
        this.selectedFilter = event.detail.value;
        this.pageNumber = 1;
        this.applyFilter();
    }

    applyFilter() {
        let data = [...this.allVehicles];

        if (this.selectedFilter === 'sold') {
            data = data.filter(v => v.isSold === true);
        } 
        else if (this.selectedFilter === 'unsold') {
            data = data.filter(v => v.isSold === false);
        }

        this.filteredVehicles = data;
        this.updatePage();
    }

    updatePage() {
        const start = (this.pageNumber - 1) * this.pageSize;
        const end = start + this.pageSize;

        this.vehicles = this.filteredVehicles.slice(start, end);
    }

    get totalPages() {
        return Math.ceil(this.filteredVehicles.length / this.pageSize);
    }

    nextPage() {
        if (this.pageNumber < this.totalPages) {
            this.pageNumber++;
            this.updatePage();
        }
    }

    prevPage() {
        if (this.pageNumber > 1) {
            this.pageNumber--;
            this.updatePage();
        }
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
}