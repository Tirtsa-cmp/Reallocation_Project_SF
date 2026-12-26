List<String> validCodes = new List<String>();
for (Schema.PicklistEntry entry : Schema.SObjectType.Account.fields.Nationality__c.getPicklistValues()) {
  if (entry.isActive()) {
    validCodes.add(entry.getValue());
  }
}

List<String> preferred = new List<String>{ 'FRA', 'ISR', 'JPN', 'USA', 'DEU' };
List<String> nationalities = new List<String>();
for (String code : preferred) {
  if (validCodes.contains(code)) {
    nationalities.add(code);
  }
}
if (nationalities.isEmpty()) {
  nationalities = validCodes;
}

List<Account> accountsToUpdate = [
  SELECT Id, Last_12_Months_Spend__c, Lifetime_Spend__c, Nationality__c
  FROM Account
  WHERE Main_SA__c != null
    AND (
      Last_12_Months_Spend__c = null
      OR Lifetime_Spend__c = null
      OR Nationality__c = null
    )
  LIMIT 2000
];

System.debug('Accounts to update: ' + accountsToUpdate.size());

Integer i = 0;
for (Account acc : accountsToUpdate) {
  if (acc.Last_12_Months_Spend__c == null) {
    acc.Last_12_Months_Spend__c = 500 + (Math.mod(i, 50) * 125);
  }
  if (acc.Lifetime_Spend__c == null) {
    acc.Lifetime_Spend__c = 2000 + (Math.mod(i, 50) * 450);
  }
  if (acc.Nationality__c == null && !nationalities.isEmpty()) {
    acc.Nationality__c = nationalities[Math.mod(i, nationalities.size())];
  }
  i++;
}

Database.SaveResult[] results = Database.update(accountsToUpdate, false);
Integer successCount = 0;
Integer errorCount = 0;
for (Integer j = 0; j < results.size(); j++) {
  if (results[j].isSuccess()) {
    successCount++;
  } else {
    errorCount++;
    for (Database.Error err : results[j].getErrors()) {
      System.debug(LoggingLevel.ERROR, accountsToUpdate[j].Id + ' -> ' + err.getFields() + ': ' + err.getMessage());
    }
  }
}
System.debug('Success: ' + successCount + ' | Errors: ' + errorCount);