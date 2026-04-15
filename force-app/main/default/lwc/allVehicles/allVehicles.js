import { LightningElement, track } from 'lwc';
import getVehicles from '@salesforce/apex/AllVehiclesController.getVehicles';
import { NavigationMixin } from 'lightning/navigation';

export default class AllVehicles extends NavigationMixin(LightningElement) {
    
    @track accountType;
    @track allVehicles = [];
    @track vehicles = [];
    @track filteredVehicles = [];
    @track searchKey = '';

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

                if (this.allVehicles.length > 0) {
                    this.accountType = this.allVehicles[0].accountType;
                }

                this.setFilterOptions(); // NEW
                this.applyFilter();
            })
            .catch(error => {
                console.error(error);
            });
<<<<<<< HEAD
=======
            
>>>>>>> 2b8a56d (15th April 2026)
    }

    handleFilterChange(event) {
        this.selectedFilter = event.detail.value;
        this.pageNumber = 1;
        this.applyFilter();
    }

    applyFilter() {
        let data = [...this.allVehicles];

        if (this.accountType === 'Service Center') {
            data = data.filter(v => v.isSold === true);
        } 
        else {
            if (this.selectedFilter === 'sold') {
                data = data.filter(v => v.isSold === true);
            } 
            else if (this.selectedFilter === 'unsold') {
                data = data.filter(v => v.isSold === false);
            }
        }
        if (this.searchKey) {
            data = data.filter(v => {
                const vin = (v.VehicleIdentificationNumber || '').toLowerCase();
                const reg = (v.VehicleRegistrationNumber || '').toLowerCase();
                const phone = (v.CurrentOwnerPhone || '').toLowerCase();

                return vin.includes(this.searchKey) ||
                    reg.includes(this.searchKey) ||
                    phone.includes(this.searchKey);
            });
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

    setFilterOptions() {
        if (this.accountType === 'Service Center') {
            this.filterOptions = [
                { label: 'All Vehicles', value: 'all' }
            ];
            this.selectedFilter = 'all';
        } else {
            this.filterOptions = [
                { label: 'All Vehicles', value: 'all' },
                { label: 'Sold Vehicles', value: 'sold' },
                { label: 'Unsold Vehicles', value: 'unsold' }
            ];
        }
    }
    handleSearchChange(event) {
        this.searchKey = event.target.value.toLowerCase();
        this.pageNumber = 1;
        this.applyFilter();
    }
}