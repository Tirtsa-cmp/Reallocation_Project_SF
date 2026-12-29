Set<Id> saIds = new Set<Id>{
  // Mets ici l'Id d'un Sales Associate visible dans ton filtre
};

List<String> validCodes = new List<String>();
for (Schema.PicklistEntry entry : Schema.SObjectType.Account.fields.Nationality__c.getPicklistValues()) {
  if (entry.isActive()) {
    validCodes.add(entry.getValue());
  }
}
System.debug('Valid Nationality__c codes: ' + validCodes);

List<Account> accounts = [
  SELECT Id, Name, Main_SA__c, Last_12_Months_Spend__c, Lifetime_Spend__c, Nationality__c
  FROM Account
  WHERE Main_SA__c IN :saIds
  LIMIT 50
];
System.debug('Accounts found: ' + accounts.size());

Integer i = 0;
for (Account acc : accounts) {
  acc.Last_12_Months_Spend__c = 500 + (i * 125);
  acc.Lifetime_Spend__c = 2000 + (i * 450);
  if (!validCodes.isEmpty()) {
    acc.Nationality__c = validCodes[Math.mod(i, validCodes.size())];
  }
  i++;
}

Database.SaveResult[] results = Database.update(accounts, false);
for (Integer j = 0; j < results.size(); j++) {
  if (!results[j].isSuccess()) {
    for (Database.Error err : results[j].getErrors()) {
      System.debug(LoggingLevel.ERROR, accounts[j].Id + ' | ' + err.getStatusCode() + ' | ' + err.getFields() + ' | ' + err.getMessage());
    }
  }
}