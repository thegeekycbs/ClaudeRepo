@IsTest
private class ReopenHighPriorityCasesBatchTest {
    @TestSetup
    static void setup() {
        insert new List<Case>{
            new Case(Subject = 'High closed 1', Priority = 'High', Status = 'Closed'),
            new Case(Subject = 'High closed 2', Priority = 'High', Status = 'Closed'),
            new Case(Subject = 'Low closed', Priority = 'Low', Status = 'Closed')
        };
    }

    @IsTest
    static void reopensOnlyHighPriorityClosedCases() {
        Test.startTest();
        Database.executeBatch(new ReopenHighPriorityCasesBatch(), 200);
        Test.stopTest();

        for (Case c : [SELECT Priority, Status, IsClosed FROM Case]) {
            if (c.Priority == 'High') {
                Assert.isFalse(c.IsClosed, 'High priority Case should be reopened');
            } else {
                Assert.areEqual('Closed', c.Status, 'Non-high Case should stay Closed');
            }
        }
    }

    @IsTest
    static void usesExplicitStatus() {
        String target = ReopenHighPriorityCasesBatch.resolveOpenStatus();

        Test.startTest();
        Database.executeBatch(new ReopenHighPriorityCasesBatch(target), 200);
        Test.stopTest();

        Assert.areEqual(2, [SELECT COUNT() FROM Case WHERE Priority = 'High' AND Status = :target]);
    }
}
