@IsTest
private class ReallocationSelectorTest {
  @TestSetup
  static void setup() {
    List<Store__c> stores = new List<Store__c>{
      new Store__c(
        Name = 'Paris',
        Store_Code__c = 'T-PAR',
        Country__c = 'FRA',
        Zone__c = 'Europe'
      ),
      new Store__c(
        Name = 'Lyon',
        Store_Code__c = 'T-LYO',
        Country__c = 'FRA',
        Zone__c = 'Europe'
      ),
      new Store__c(
        Name = 'Tokyo',
        Store_Code__c = 'T-TYO',
        Country__c = 'JPN',
        Zone__c = 'Asia'
      )
    };
    insert stores;

    List<User__c> sas = new List<User__c>{
      new User__c(Name = 'Sa Paris', Store__c = stores[0].Id),
      new User__c(Name = 'Sa Lyon', Store__c = stores[1].Id),
      new User__c(Name = 'Sa Tokyo', Store__c = stores[2].Id)
    };
    insert sas;

    Id personRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
      .get('PersonAccount')
      .getRecordTypeId();

    List<Account> clients = new List<Account>{
      new Account(
        RecordTypeId = personRecordTypeId,
        LastName = 'Client 1',
        Main_SA__c = sas[0].Id,
        Main_Store__c = stores[0].Id,
        Segment__c = 'Elite'
      ),
      new Account(
        RecordTypeId = personRecordTypeId,
        LastName = 'Client 2',
        Main_SA__c = sas[0].Id,
        Main_Store__c = stores[0].Id,
        Segment__c = 'GC'
      ),
      new Account(
        RecordTypeId = personRecordTypeId,
        LastName = 'Client 3',
        Main_SA__c = sas[0].Id,
        Main_Store__c = stores[0].Id,
        Segment__c = 'Inactive'
      ),
      new Account(
        RecordTypeId = personRecordTypeId,
        LastName = 'Client Lyon',
        Main_SA__c = sas[1].Id,
        Main_Store__c = stores[1].Id,
        Segment__c = 'VGC'
      )
    };
    insert clients;
  }

  @IsTest
  private static void getClientsReturnsFirstPage() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];

    Test.startTest();
    List<Account> page1 = ReallocationSelector.getClients(
      new List<Id>{ saParis.Id },
      null,
      null,
      2
    );
    Test.stopTest();

    Assert.areEqual(
      2,
      page1.size(),
      'First page with size 2 should return 2 clients'
    );
  }

  @IsTest
  private static void getClientsReturnsNextPageAfterLastId() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];

    List<Id> expectedIds = new List<Id>();
    for (Account acc : [
      SELECT Id
      FROM Account
      WHERE Main_SA__c = :saParis.Id
    ]) {
      expectedIds.add(acc.Id);
    }
    expectedIds.sort();

    Test.startTest();
    List<Account> page1 = ReallocationSelector.getClients(
      new List<Id>{ saParis.Id },
      null,
      null,
      2
    );
    Id lastId = page1[page1.size() - 1].Id;
    List<Account> page2 = ReallocationSelector.getClients(
      new List<Id>{ saParis.Id },
      null,
      lastId,
      2
    );
    Test.stopTest();

    Assert.areEqual(2, page1.size(), 'First page should return 2 clients');
    Assert.areEqual(
      1,
      page2.size(),
      'Second page should return the remaining client'
    );
    Assert.areEqual(
      expectedIds[0],
      page1[0].Id,
      'First record should match smallest sorted Id'
    );
    Assert.areEqual(
      expectedIds[2],
      page2[0].Id,
      'Last record should appear on page 2'
    );
  }

  @IsTest
  private static void getClientsExcludesOtherSas() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];
    User__c saLyon = [SELECT Id FROM User__c WHERE Name = 'Sa Lyon' LIMIT 1];

    Set<Id> lyonClientIds = new Map<Id, Account>(
        [SELECT Id FROM Account WHERE Main_SA__c = :saLyon.Id]
      )
      .keySet();

    Test.startTest();
    List<Account> results = ReallocationSelector.getClients(
      new List<Id>{ saParis.Id },
      null,
      null,
      50
    );
    Test.stopTest();

    Assert.areEqual(
      3,
      results.size(),
      'Only Sa Paris clients should be returned'
    );
    for (Account acc : results) {
      Assert.isFalse(
        lyonClientIds.contains(acc.Id),
        'Sa Lyon clients must be excluded'
      );
    }
  }

  @IsTest
  private static void getClientsWithoutSaReturnsNothing() {
    Test.startTest();
    List<Account> results = ReallocationSelector.getClients(
      new List<Id>(),
      null,
      null,
      50
    );
    Test.stopTest();

    Assert.isTrue(
      results.isEmpty(),
      'Empty SA list should return an empty list'
    );
  }

  @IsTest
  static void getStoreCountriesReturnsEachCountryOnce() {
    List<String> countries = ReallocationSelector.getStoreCountries();

    Assert.areEqual(2, countries.size(), 'France and Japan only');
    Assert.areEqual('FRA', countries[0], 'Countries are sorted');
    Assert.areEqual('JPN', countries[1], 'Countries are sorted');
  }

  @IsTest
  static void getStoresFiltersByCountry() {
    List<Store__c> stores = ReallocationSelector.getStores(
      new List<String>{ 'FRA' }
    );

    Assert.areEqual(2, stores.size(), 'Two French stores');
    Assert.areEqual('Lyon', stores[0].Name, 'Stores are sorted by name');
  }

  @IsTest
  static void getStoresWithoutCountryReturnsNothing() {
    Assert.isTrue(
      ReallocationSelector.getStores(new List<String>()).isEmpty(),
      'No country, no store'
    );
  }

  @IsTest
  static void getSalesAssociatesFiltersByStore() {
    Store__c paris = [SELECT Id FROM Store__c WHERE Name = 'Paris'];

    List<User__c> sas = ReallocationSelector.getSalesAssociates(
      new List<Id>{ paris.Id }
    );

    Assert.areEqual(1, sas.size(), 'One SA in Paris');
    Assert.areEqual('Sa Paris', sas[0].Name, 'The Paris SA');
  }
}
