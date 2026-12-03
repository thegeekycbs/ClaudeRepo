import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import LOCALE from '@salesforce/i18n/locale';
import CURRENCY from '@salesforce/i18n/currency';
import getAccounts from '@salesforce/apex/AccountListController.getAccounts';

const AVATAR_COLORS = ['blue', 'purple', 'teal', 'orange', 'pink', 'green'];
const EMPTY = '—';

export default class AccountList extends NavigationMixin(LightningElement) {
    @api displayCount = 2;

    accounts = [];
    totalCount = 0;
    error;
    isLoading = true;

    currencyFormatter = new Intl.NumberFormat(LOCALE, {
        style: 'currency',
        currency: CURRENCY,
        maximumFractionDigits: 0
    });

    @wire(getAccounts, { displayCount: '$displayCount' })
    wiredAccounts({ data, error }) {
        if (data) {
            this.accounts = (data.accounts || []).map((acc) => this.toViewModel(acc));
            this.totalCount = data.totalCount || 0;
            this.error = undefined;
            this.isLoading = false;
        } else if (error) {
            this.accounts = [];
            this.totalCount = 0;
            this.error = this.reduceError(error);
            this.isLoading = false;
        }
    }

    toViewModel(acc) {
        const name = acc.Name || '';
        const rating = acc.Rating || '';
        const ratingKey = rating.toLowerCase();
        return {
            id: acc.Id,
            name,
            initial: name ? name.charAt(0).toUpperCase() : '?',
            avatarClass: `avatar avatar_${this.colorFor(name)}`,
            industry: acc.Industry || EMPTY,
            phone: acc.Phone || EMPTY,
            revenue:
                acc.AnnualRevenue != null
                    ? this.currencyFormatter.format(acc.AnnualRevenue)
                    : EMPTY,
            rating: rating || EMPTY,
            ratingClass: `rating-value rating_${ratingKey || 'none'}`,
            isHot: ratingKey === 'hot'
        };
    }

    colorFor(name) {
        let hash = 0;
        for (let i = 0; i < name.length; i++) {
            hash = (hash * 31 + name.charCodeAt(i)) % 1000003;
        }
        return AVATAR_COLORS[hash % AVATAR_COLORS.length];
    }

    reduceError(error) {
        if (Array.isArray(error?.body)) {
            return error.body.map((e) => e.message).join(', ');
        }
        return error?.body?.message || error?.message || 'Unknown error';
    }

    get hasAccounts() {
        return this.accounts.length > 0;
    }

    get showEmpty() {
        return !this.isLoading && !this.error && !this.hasAccounts;
    }

    get showingText() {
        return `Showing ${this.accounts.length} of ${this.totalCount} Accounts`;
    }

    handleCardClick(event) {
        const recordId = event.currentTarget.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId, objectApiName: 'Account', actionName: 'view' }
        });
    }

    handleCardKeydown(event) {
        if (event.key === 'Enter' || event.key === ' ') {
            event.preventDefault();
            this.handleCardClick(event);
        }
    }
}
