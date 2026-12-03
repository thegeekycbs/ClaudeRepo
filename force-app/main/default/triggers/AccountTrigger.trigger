trigger AccountTrigger on Account(
  before insert,
  before update,
  after insert,
  after update
) {
  AccountTriggerHandler handler = new AccountTriggerHandler();

  switch on Trigger.operationType {
    when BEFORE_INSERT {
      handler.beforeInsert(Trigger.new);
    }
    when BEFORE_UPDATE {
      handler.beforeUpdate(Trigger.new, Trigger.oldMap);
    }
    when AFTER_INSERT {
      handler.afterInsert(Trigger.new, Trigger.newMap);
    }
    when AFTER_UPDATE {
      handler.afterUpdate(Trigger.new, Trigger.oldMap);
    }
  }
}
