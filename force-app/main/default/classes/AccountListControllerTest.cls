@IsTest
private class AccountListControllerTest {
    @TestSetup
    static void setup() {
        insert new List<Account>{
            new Account(Name = 'Acme Corporation', AnnualRevenue = 5200000, Rating = 'Hot'),
            new Account(Name = 'Global Industries', AnnualRevenue = 1850000, Rating = 'Warm'),
            new Account(Name = 'Beta LLC', AnnualRevenue = 900000, Rating = 'Cold'),
            new Account(Name = 'Gamma Inc', AnnualRevenue = 500000),
            new Account(Name = 'Delta Co', AnnualRevenue = 250000),
            new Account(Name = 'Epsilon Ltd', AnnualRevenue = 100000),
            new Account(Name = 'Zeta No Revenue')
        };
    }

    @IsTest
    static void returnsRequestedCountAndTotal() {
        Test.startTest();
        AccountListController.AccountListResult result = AccountListController.getAccounts(3);
        Test.stopTest();

        Assert.areEqual(7, result.totalCount, 'Total should count every Account');
        Assert.areEqual(3, result.accounts.size(), 'Should return the requested number of Accounts');
        Assert.areEqual('Acme Corporation', result.accounts[0].Name, 'Highest revenue should come first');
        Assert.areEqual('Global Industries', result.accounts[1].Name, 'Second highest revenue should be second');
    }

    @IsTest
    static void clampsDisplayCount() {
        Assert.areEqual(2, AccountListController.getAccounts(1).accounts.size(), 'Below 2 should clamp to 2');
        Assert.areEqual(5, AccountListController.getAccounts(10).accounts.size(), 'Above 5 should clamp to 5');
        Assert.areEqual(2, AccountListController.getAccounts(null).accounts.size(), 'Null should default to 2');
    }

    @IsTest
    static void searchMatchesPartialNameIgnoringCaseAndSpaces() {
        List<Account> results = AccountListController.searchAccountsByName(' aCmE ');

        Assert.areEqual(1, results.size(), 'Only one Account name contains the term');
        Assert.areEqual('Acme Corporation', results[0].Name, 'Match should ignore case and outer spaces');
    }

    @IsTest
    static void searchReturnsMatchesInNameOrder() {
        List<Account> results = AccountListController.searchAccountsByName('in');

        Assert.areEqual(2, results.size(), 'Two Account names contain the term');
        Assert.areEqual('Gamma Inc', results[0].Name, 'Results should be sorted by name');
        Assert.areEqual('Global Industries', results[1].Name, 'Results should be sorted by name');
    }

    @IsTest
    static void searchReturnsEmptyListWithoutMatches() {
        Assert.isTrue(AccountListController.searchAccountsByName('No Such Account').isEmpty(), 'No match');
        Assert.isTrue(AccountListController.searchAccountsByName('  ').isEmpty(), 'Blank term');
        Assert.isTrue(AccountListController.searchAccountsByName(null).isEmpty(), 'Null term');
    }

    @IsTest
    static void searchTreatsWildcardsLiterally() {
        insert new List<Account>{
            new Account(Name = '50% Off Store'),
            new Account(Name = 'Under_score Ltd')
        };

        List<Account> percent = AccountListController.searchAccountsByName('%');
        Assert.areEqual(1, percent.size(), 'A percent sign should not match every Account');
        Assert.areEqual('50% Off Store', percent[0].Name, 'A percent sign should match itself');

        List<Account> underscore = AccountListController.searchAccountsByName('_');
        Assert.areEqual(1, underscore.size(), 'An underscore should not match every Account');
        Assert.areEqual('Under_score Ltd', underscore[0].Name, 'An underscore should match itself');
    }
}
