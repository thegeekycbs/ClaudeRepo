/**
 * Holds all logic for AccountTrigger. Methods receive the full batch of records,
 * so keep SOQL and DML outside loops.
 */
public with sharing class AccountTriggerHandler {
  public void beforeInsert(List<Account> newAccounts) {
    // TODO: set defaults or validate new Accounts (no DML needed to change them here)
  }

  public void beforeUpdate(List<Account> newAccounts, Map<Id, Account> oldMap) {
    // TODO: validate or adjust changed Accounts, comparing with oldMap
  }

  public void afterInsert(List<Account> newAccounts, Map<Id, Account> newMap) {
    // TODO: create or update related records for new Accounts
  }

  public void afterUpdate(List<Account> newAccounts, Map<Id, Account> oldMap) {
    // TODO: update related records for changed Accounts, comparing with oldMap
  }
}
