import { LightningElement, wire, track } from 'lwc';
import getFeedbackReport from '@salesforce/apex/FeedbackReportController.getFeedbackReport';
import getFeedbackReportCSV from '@salesforce/apex/FeedbackReportController.getFeedbackReportCSV';
import getFeedbackReportFiltered from '@salesforce/apex/FeedbackReportController.getFeedbackReportFiltered';

export default class FeedbackReportLwc extends LightningElement {
    @track reportData = [];
    @track columns = [];
    filterValues='None';
    //dateFilter=false;
    
    monthFilter = false;
    rangeFilter = false;
    startDate = '';
    endDate = '';
    monthValue='';

    page = 1;
    pageSize = 2;   // You can change this value
    totalPages = 0;
    allData = [];     // holds full result

    @wire(getFeedbackReport)
    wiredReport({ data, error }) {
        debugger;
        if (data) {
            // this.reportData = data;
            this.allData = data;
            this.totalPages = Math.ceil(this.allData.length / this.pageSize);
            this.page = 1;
            this.setPageData();

            if (data.length > 0) {
                const standardFields = [
                    'feedbackName',
                    'feedbackId',
                    'status',
                    'serviceCenter',
                    'city',
                    'workOrderNumber',
                    'jobType',
                    'serviceAdvisor'
                ];

                
                let dynamicColumns = Object.keys(data[0])
                    .filter(key => !standardFields.includes(key))
                    .map(key => ({ label: key, fieldName: key }));

                
                this.columns = [
                    { label: 'Feedback Name', fieldName: 'feedbackName' },
                    { label: 'Feedback ID', fieldName: 'feedbackId' },
                    { label: 'Status', fieldName: 'status' },
                    { label: 'Service Center', fieldName: 'serviceCenter' },
                    { label: 'City', fieldName: 'city' },
                    { label: 'Work Order', fieldName: 'workOrderNumber' },
                    { label: 'Job Type', fieldName: 'jobType' },
                    { label: 'Service Advisor', fieldName: 'serviceAdvisor' },
                    ...dynamicColumns
                ];
            }

        } else if (error) {
            console.error('Error fetching feedback report:', error);
        }
    }

    
    get filterOptions(){
        return[
            {label:'None',value:'None'},
            {label:'Month',value:'Month'},
            {label:'Range',value:'Range'}
        ]
    }
    get monthOptions(){
        return [
            {label:'January',value:'January'},
            {label:'February',value:'February'},
            {label:'March',value:'March'},
            {label:'April',value:'April'},
            {label:'May',value:'May'},
            {label:'June',value:'June'},
            {label:'July',value:'July'},
            {label:'August',value:'August'},
            {label:'September',value:'September'},
            {label:'October',value:'October'},
            {label:'November',value:'November'},
            {label:'December',value:'December'},
        ]
    }
    handleFilterChange(event){
        this.filterValues = event.detail.value;
        console.log('this.filterValues===>',this.filterValues);
        if(this.filterValues === 'Range'){
            this.rangeFilter = true;
            this.monthFilter = false;
            this.monthValue='';
        }else if(this.filterValues === 'Month'){
               this.monthFilter = true;
               this.rangeFilter = false;
                this.startDate='';
                this.endDate='';   
        }else if(this.filterValues === 'None'){
               this.rangeFilter = false;
               this.monthFilter = false;
               
               this.monthValue='';
               this.startDate='';
               this.endDate='';
        }
    }
    handleMonthChange(event){
        this.monthValue = event.detail.value;
        console.log('this.monthValue==>',this.monthValue);
    }
    handleStartDateChange(event){
         this.startDate = event.target.value;
         console.log('this.startDate===>',this.startDate);

    }
    handleEndDateChange(event){
         this.endDate = event.target.value;
         console.log('this.endDate===>',this.endDate);
    }

    async handleSearchForFeedback() {
        debugger;
    let filterType = this.filterValues;   // None / Month / Range
    let monthName = this.monthValue;
    let startDate = this.startDate;
    let endDate = this.endDate;

    try {
        const result = await getFeedbackReportFiltered({
            filterType: filterType,
            monthName: monthName,
            startDate: startDate,
            endDate: endDate
        });

        // this.reportData = result;
        // console.log('this.reportData===>',JSON.stringify(this.reportData));
        // //console.log('Length of Filtered Data Is ===>',result.length());
        // this.setPageData();

        this.allData = result || [];

        // Reset page values
        this.totalPages = Math.ceil(this.allData.length / this.pageSize);
        this.page = 1;

        // Load the first page
        this.setPageData();

    } catch (error) {
        console.error('Error fetching filtered feedback:', JSON.stringify(error));
    }
}

//     async handleDownload() {
//     debugger;
//     try {
//         const base64Data = await getFeedbackReportCSV();

//         const downloadLink = document.createElement('a');
//         downloadLink.href = 'data:text/csv;base64,' + base64Data;
//         downloadLink.download = 'Feedback_Report.csv';

       
//         document.body.appendChild(downloadLink);
//         downloadLink.click();
//         document.body.removeChild(downloadLink);

//     } catch (error) {
//         console.error('Error downloading CSV:', JSON.stringify(error));
//     }
// }

async handleDownload() {
    try {
        // Pass current page data to Apex
        const base64Data = await getFeedbackReportCSV({
            pageData: this.reportData
        });

        const downloadLink = document.createElement('a');
        downloadLink.href = 'data:text/csv;base64,' + base64Data;
        downloadLink.download = 'Feedback_Report.csv';

        document.body.appendChild(downloadLink);
        downloadLink.click();
        document.body.removeChild(downloadLink);

    } catch (error) {
        console.error('Error downloading CSV:', JSON.stringify(error));
    }
}

/////Pagination Logic
setPageData() {
    const start = (this.page - 1) * this.pageSize;
    const end = this.page * this.pageSize;
    this.reportData = this.allData.slice(start, end);
}

get disablePrevious() {
    return this.page <= 1;
}

get disableNext() {
    return this.page >= this.totalPages;
}

handlePrevious() {
    if (this.page > 1) {
        this.page--;
        this.setPageData();
    }
}

handleNext() {
    if (this.page < this.totalPages) {
        this.page++;
        this.setPageData();
    }
}
/////////////////////Upto Here

}