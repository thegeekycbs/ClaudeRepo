/**
 * Backs the accountList LWC. Returns the top few Accounts (by Annual Revenue)
 * plus the total number of Accounts the running user can see.
 * Only the displayed rows are queried, so this scales past the 50k SOQL row limit.
 * Also searches Accounts by name.
 * Update this to deploy via Salesforce MCP
 */
public with sharing class AccountListController {
    private static final Integer MIN_COUNT = 2;
    private static final Integer MAX_COUNT = 5;
    private static final Integer MAX_SEARCH_RESULTS = 50;

    public class AccountListResult {
        @AuraEnabled
        public List<Account> accounts;
        @AuraEnabled
        public Integer totalCount;
    }

    @AuraEnabled(cacheable=true)
    public static AccountListResult getAccounts(Integer displayCount) {
        Integer limitSize = clamp(displayCount);

        AccountListResult result = new AccountListResult();
        result.totalCount = [SELECT COUNT() FROM Account WITH USER_MODE];
        result.accounts = [
            SELECT Id, Name, Industry, Phone, AnnualRevenue, Rating
            FROM Account
            WITH USER_MODE
            ORDER BY AnnualRevenue DESC NULLS LAST, Name
            LIMIT :limitSize
        ];
        return result;
    }

    @AuraEnabled(cacheable=true)
    public static List<Account> searchAccountsByName(String searchTerm) {
        if (String.isBlank(searchTerm)) {
            return new List<Account>();
        }
        // Escape LIKE wildcards so they are matched literally
        String escaped = searchTerm.trim()
            .replace('\\', '\\\\')
            .replace('%', '\\%')
            .replace('_', '\\_');
        String pattern = '%' + escaped + '%';
        return [
            SELECT Id, Name, Industry, Phone, AnnualRevenue, Rating
            FROM Account
            WHERE Name LIKE :pattern
            WITH USER_MODE
            ORDER BY Name
            LIMIT :MAX_SEARCH_RESULTS
        ];
    }

    private static Integer clamp(Integer value) {
        if (value == null) {
            return MIN_COUNT;
        }
        return Math.max(MIN_COUNT, Math.min(MAX_COUNT, value));
    }
}
