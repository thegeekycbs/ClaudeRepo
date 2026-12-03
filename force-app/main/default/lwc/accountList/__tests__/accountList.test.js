import { createElement } from 'lwc';
import AccountList from 'c/accountList';
import getAccounts from '@salesforce/apex/AccountListController.getAccounts';

jest.mock(
    '@salesforce/apex/AccountListController.getAccounts',
    () => {
        const { createApexTestWireAdapter } = require('@salesforce/sfdx-lwc-jest');
        return { default: createApexTestWireAdapter(jest.fn()) };
    },
    { virtual: true }
);

const MOCK_DATA = {
    totalCount: 247,
    accounts: [
        {
            Id: '001000000000001AAA',
            Name: 'Acme Corporation',
            Industry: 'Technology',
            Phone: '(415) 555-1234',
            AnnualRevenue: 5200000,
            Rating: 'Hot'
        },
        {
            Id: '001000000000002AAA',
            Name: 'Global Industries',
            Industry: 'Manufacturing',
            Phone: '(312) 555-9876',
            AnnualRevenue: 1850000,
            Rating: 'Warm'
        }
    ]
};

function flushPromises() {
    return Promise.resolve();
}

describe('c-account-list', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('renders account cards and the total count', async () => {
        const element = createElement('c-account-list', { is: AccountList });
        document.body.appendChild(element);

        getAccounts.emit(MOCK_DATA);
        await flushPromises();

        const cards = element.shadowRoot.querySelectorAll('.card');
        expect(cards.length).toBe(2);

        const names = [...element.shadowRoot.querySelectorAll('.account-name')].map((n) => n.textContent);
        expect(names).toEqual(['Acme Corporation', 'Global Industries']);

        const revenue = element.shadowRoot.querySelector('.revenue');
        expect(revenue.textContent).toBe('$5,200,000');

        expect(element.shadowRoot.querySelector('.hot-icon')).not.toBeNull();
        expect(element.shadowRoot.querySelector('.rating_warm')).not.toBeNull();

        const footer = element.shadowRoot.querySelector('.footer');
        expect(footer.textContent).toBe('Showing 2 of 247 Accounts');
    });

    it('shows an empty message when there are no accounts', async () => {
        const element = createElement('c-account-list', { is: AccountList });
        document.body.appendChild(element);

        getAccounts.emit({ totalCount: 0, accounts: [] });
        await flushPromises();

        expect(element.shadowRoot.querySelector('.card')).toBeNull();
        expect(element.shadowRoot.querySelector('.message').textContent).toBe('No accounts found.');
    });

    it('shows an error message when the Apex call fails', async () => {
        const element = createElement('c-account-list', { is: AccountList });
        document.body.appendChild(element);

        getAccounts.error({ message: 'Insufficient access' });
        await flushPromises();

        const error = element.shadowRoot.querySelector('.message_error');
        expect(error).not.toBeNull();
        expect(error.textContent).toBe('Insufficient access');
    });
});
