/**
 * Reopens Cases where Priority = 'High' and Status = 'Closed'.
 *
 * Run with the default open status:
 *   Database.executeBatch(new ReopenHighPriorityCasesBatch(), 200);
 * Or choose the status to reopen to:
 *   Database.executeBatch(new ReopenHighPriorityCasesBatch('Working'), 200);
 */
public without sharing class ReopenHighPriorityCasesBatch implements Database.Batchable<SObject>, Database.Stateful {
    private final String reopenStatus;
    private Integer successCount = 0;
    private Integer errorCount = 0;

    public ReopenHighPriorityCasesBatch() {
        this(null);
    }

    public ReopenHighPriorityCasesBatch(String reopenStatus) {
        this.reopenStatus = String.isBlank(reopenStatus) ? resolveOpenStatus() : reopenStatus;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator(
            [SELECT Id, Status FROM Case WHERE Priority = 'High' AND Status = 'Closed']
        );
    }

    public void execute(Database.BatchableContext bc, List<Case> scope) {
        for (Case c : scope) {
            c.Status = reopenStatus;
        }

        // allOrNone = false: one bad record does not roll back the whole chunk
        List<Database.SaveResult> results = Database.update(scope, false);
        for (Integer i = 0; i < results.size(); i++) {
            if (results[i].isSuccess()) {
                successCount++;
            } else {
                errorCount++;
                System.debug(
                    LoggingLevel.ERROR,
                    'Failed to reopen Case ' + scope[i].Id + ': ' + results[i].getErrors()[0].getMessage()
                );
            }
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug(
            'ReopenHighPriorityCasesBatch finished. Reopened: ' + successCount +
            ', failed: ' + errorCount + ', status used: ' + reopenStatus
        );
    }

    /**
     * Uses a Case status named 'Open' if the org has one, otherwise the
     * org's default (non-closed) Case status, which is 'New' in a standard org.
     */
    @TestVisible
    private static String resolveOpenStatus() {
        List<CaseStatus> statuses = [
            SELECT ApiName, IsDefault
            FROM CaseStatus
            WHERE IsClosed = false
            ORDER BY SortOrder
        ];
        String defaultStatus;
        for (CaseStatus s : statuses) {
            if (s.ApiName == 'Open') {
                return s.ApiName;
            }
            if (s.IsDefault) {
                defaultStatus = s.ApiName;
            }
        }
        if (defaultStatus != null) {
            return defaultStatus;
        }
        return statuses.isEmpty() ? 'New' : statuses[0].ApiName;
    }
}
