import { LightningElement } from 'lwc';

export default class JiraRedirect extends LightningElement {
    connectedCallback() {
        window.open("https://rivermobility.atlassian.net/servicedesk/customer/portal/3/group/8/create/22", "_blank");
    }
}