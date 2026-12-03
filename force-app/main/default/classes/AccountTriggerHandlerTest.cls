/**
 * Covers all four AccountTrigger events. The handler only has TODOs so far, so
 * these tests check that saves succeed. Add assertions with the business logic.
 */
@IsTest
private class AccountTriggerHandlerTest {
  private static final Integer BATCH_SIZE = 200;

  private static List<Account> buildAccounts() {
    List<Account> accounts = new List<Account>();
    for (Integer i = 0; i < BATCH_SIZE; i++) {
      accounts.add(new Account(Name = 'Trigger Test ' + i));
    }
    return accounts;
  }

  @IsTest
  static void insertsAccountsInBulk() {
    Test.startTest();
    insert buildAccounts();
    Test.stopTest();

    // TODO: assert the before insert and after insert logic
    Assert.areEqual(
      BATCH_SIZE,
      [SELECT COUNT() FROM Account],
      'All Accounts should be inserted'
    );
  }

  @IsTest
  static void updatesAccountsInBulk() {
    List<Account> accounts = buildAccounts();
    insert accounts;
    for (Account acc : accounts) {
      acc.Industry = 'Technology';
    }

    Test.startTest();
    update accounts;
    Test.stopTest();

    // TODO: assert the before update and after update logic
    Assert.areEqual(
      BATCH_SIZE,
      [SELECT COUNT() FROM Account WHERE Industry = 'Technology'],
      'All Accounts should be updated'
    );
  }
}
