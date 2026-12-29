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
  private static void getClientsFiltersBySegment() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];
    ClientFilter filter = new ClientFilter();
    filter.segments = new List<String>{ 'Elite', 'GC' };

    Integer total = [
      SELECT COUNT()
      FROM Account
      WHERE Main_SA__c = :saParis.Id
    ];
    Assert.isTrue(total > 2, 'The test needs a client outside the filter');

    List<Account> results = ReallocationSelector.getClients(
      new List<Id>{ saParis.Id },
      filter,
      null,
      50
    );

    Assert.areEqual(
      2,
      results.size(),
      'Only clients with segments Elite and GC should be returned'
    );
    for (Account client : results) {
      Assert.isTrue(
        client.Segment__c == 'Elite' || client.Segment__c == 'GC',
        'Only the filtered segments are returned'
      );
    }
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
  private static void getClientsWithNullSaReturnsNothing() {
    Test.startTest();
    List<Account> results = ReallocationSelector.getClients(
      null,
      null,
      null,
      50
    );
    Test.stopTest();

    Assert.isTrue(
      results.isEmpty(),
      'Null SA list should return an empty list'
    );
  }

  @IsTest
  private static void getClientsInvalidPageSizeThrows() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];

    Test.startTest();
    try {
      ReallocationSelector.getClients(
        new List<Id>{ saParis.Id },
        null,
        null,
        0
      );
      Assert.fail(
        'Expected IllegalArgumentException for non-positive pageSize'
      );
    } catch (IllegalArgumentException e) {
      Assert.isTrue(
        e.getMessage().contains('pageSize'),
        'Error message should mention pageSize'
      );
    }
    Test.stopTest();
  }

  @IsTest
  private static void getClientsFiltersByClientCountries() {
    Store__c paris = [SELECT Id FROM Store__c WHERE Name = 'Paris' LIMIT 1];
    Store__c tokyo = [SELECT Id FROM Store__c WHERE Name = 'Tokyo' LIMIT 1];
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];
    User__c saTokyo = [SELECT Id FROM User__c WHERE Name = 'Sa Tokyo' LIMIT 1];

    Id personRecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
      .get('PersonAccount')
      .getRecordTypeId();

    Account tokyoClient = new Account(
      RecordTypeId = personRecordTypeId,
      LastName = 'Client Tokyo',
      Main_SA__c = saTokyo.Id,
      Main_Store__c = tokyo.Id,
      Segment__c = 'Elite'
    );
    insert tokyoClient;

    ClientFilter filter = new ClientFilter();
    filter.clientCountries = new List<String>{ 'JPN' };

    Test.startTest();
    List<Account> results = ReallocationSelector.getClients(
      new List<Id>{ saParis.Id, saTokyo.Id },
      filter,
      null,
      50
    );
    Test.stopTest();

    Assert.areEqual(1, results.size(), 'Only JPN clients should be returned');
    Assert.areEqual(tokyoClient.Id, results[0].Id, 'Should match Tokyo client');
    Assert.areNotEqual(paris.Id, results[0].Main_Store__c);
  }

  @IsTest
  private static void getClientsIgnoresEmptyClientCountries() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];
    ClientFilter filter = new ClientFilter();
    filter.clientCountries = new List<String>();

    Test.startTest();
    List<Account> results = ReallocationSelector.getClients(
      new List<Id>{ saParis.Id },
      filter,
      null,
      50
    );
    Test.stopTest();

    Assert.areEqual(
      3,
      results.size(),
      'Empty clientCountries list should not filter out clients'
    );
  }

  @IsTest
  private static void getClientsSearchesByNameAndIgnoresBlank() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];

    ClientFilter blankFilter = new ClientFilter();
    blankFilter.searchTerm = '   ';

    ClientFilter nameFilter = new ClientFilter();
    nameFilter.searchTerm = 'Client 2';

    Test.startTest();
    List<Account> blankResults = ReallocationSelector.getClients(
      new List<Id>{ saParis.Id },
      blankFilter,
      null,
      50
    );
    List<Account> nameResults = ReallocationSelector.getClients(
      new List<Id>{ saParis.Id },
      nameFilter,
      null,
      50
    );
    Test.stopTest();

    Assert.areEqual(3, blankResults.size(), 'Blank searchTerm is ignored');
    Assert.areEqual(1, nameResults.size(), 'Should match Client 2');
    Assert.areEqual('Client 2', nameResults[0].Name);
  }

  @IsTest
  private static void getClientsSearchesByExactId() {
    Account target = [
      SELECT Id
      FROM Account
      WHERE LastName = 'Client 1'
      LIMIT 1
    ];
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];

    ClientFilter filter = new ClientFilter();
    filter.searchTerm = String.valueOf(target.Id);

    Test.startTest();
    List<Account> results = ReallocationSelector.getClients(
      new List<Id>{ saParis.Id },
      filter,
      null,
      50
    );
    Test.stopTest();

    Assert.areEqual(1, results.size(), 'Should match exact Account Id');
    Assert.areEqual(target.Id, results[0].Id);
  }

  @IsTest
  private static void getClientsEscapesLikeTokens() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];

    ClientFilter filter = new ClientFilter();
    filter.searchTerm = '%_';

    Test.startTest();
    List<Account> results = ReallocationSelector.getClients(
      new List<Id>{ saParis.Id },
      filter,
      null,
      50
    );
    Test.stopTest();

    Assert.areEqual(
      0,
      results.size(),
      'Wildcard characters must be escaped, not treated as SOQL wildcards'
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

  private static List<Id> getAllSaIds() {
    Map<Id, User__c> saMap = new Map<Id, User__c>([SELECT Id FROM User__c]);
    return new List<Id>(saMap.keySet());
  }

  @IsTest
  static void getClientsWithEmptyFilterListsReturnsAll() {
    List<Id> saIds = getAllSaIds();

    Test.startTest();
    List<Account> baseline = ReallocationSelector.getClients(
      saIds,
      null,
      null,
      50
    );

    ClientFilter emptyFilter = new ClientFilter();
    emptyFilter.segments = new List<String>();
    emptyFilter.clientCountries = new List<String>();
    emptyFilter.mainStoreIds = new List<Id>();

    List<Account> results = ReallocationSelector.getClients(
      saIds,
      emptyFilter,
      null,
      50
    );
    Test.stopTest();

    Assert.areEqual(
      baseline.size(),
      results.size(),
      'Empty filter lists must return the same results as no filter'
    );
  }

  @IsTest
  static void getClientsFiltersByClientCountry() {
    List<Id> saIds = getAllSaIds();
    Store__c store = [
      SELECT Id, Country__c
      FROM Store__c
      WHERE Name = 'Paris'
      LIMIT 1
    ];
    String targetCountry = store.Country__c;
    ClientFilter filter = new ClientFilter();
    filter.clientCountries = new List<String>{ targetCountry };

    Test.startTest();
    List<Account> results = ReallocationSelector.getClients(
      saIds,
      filter,
      null,
      50
    );
    Test.stopTest();
    Assert.isFalse(
      results.isEmpty(),
      'Expected at least one client for ' + targetCountry
    );
    for (Account acc : results) {
      Assert.isNotNull(acc.Main_Store__r, 'Client should have a Main_Store__r');
      Assert.areEqual(
        targetCountry,
        acc.Main_Store__r.Country__c,
        'All returned clients must match the requested country'
      );
    }
  }

  @IsTest
  static void getClientsFiltersByMainStore() {
    List<Id> saIds = getAllSaIds();
    Store__c targetStore = [
      SELECT Id
      FROM Store__c
      WHERE Name = 'Paris'
      LIMIT 1
    ];

    ClientFilter filter = new ClientFilter();
    filter.mainStoreIds = new List<Id>{ targetStore.Id };

    Test.startTest();
    List<Account> results = ReallocationSelector.getClients(
      saIds,
      filter,
      null,
      50
    );
    Test.stopTest();

    Assert.isFalse(results.isEmpty(), 'Expected at least one client for Paris');
    for (Account acc : results) {
      Assert.areEqual(
        targetStore.Id,
        acc.Main_Store__c,
        'All returned clients must match the requested store'
      );
    }
  }

  @IsTest
  static void getClientsCombinesMultipleFilters() {
    List<Id> saIds = getAllSaIds();
    Store__c targetStore = [
      SELECT Id, Country__c
      FROM Store__c
      WHERE Name = 'Paris'
      LIMIT 1
    ];

    ClientFilter filter = new ClientFilter();
    filter.segments = new List<String>{ 'VIP' };
    filter.clientCountries = new List<String>{ targetStore.Country__c };
    filter.mainStoreIds = new List<Id>{ targetStore.Id };

    Test.startTest();
    List<Account> results = ReallocationSelector.getClients(
      saIds,
      filter,
      null,
      50
    );
    Test.stopTest();

    for (Account acc : results) {
      Assert.areEqual('VIP', acc.Segment__c);
      Assert.areEqual(targetStore.Id, acc.Main_Store__c);
    }
  }

  @IsTest
  static void getClientStoresReturnsEmptyWhenNoSas() {
    Assert.isTrue(ReallocationSelector.getClientStores(null).isEmpty());
    Assert.isTrue(
      ReallocationSelector.getClientStores(new List<Id>()).isEmpty()
    );
  }

  @IsTest
  static void getClientStoresReturnsDistinctStoresForSas() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];

    Test.startTest();
    List<Store__c> stores = ReallocationSelector.getClientStores(
      new List<Id>{ saParis.Id }
    );
    Test.stopTest();

    Assert.isFalse(stores.isEmpty(), 'Expected at least one client store');
  }

  @IsTest
  static void getSegmentPicklistEntriesReturnsActiveEntries() {
    Test.startTest();
    List<Schema.PicklistEntry> entries = ReallocationSelector.getSegmentPicklistEntries();
    Test.stopTest();

    Assert.isNotNull(entries);
    for (Schema.PicklistEntry entry : entries) {
      Assert.isTrue(
        entry.isActive(),
        'Only active picklist entries should be returned'
      );
    }
  }

  @IsTest
  static void getCountryLabelsByValueReturnsActiveLabels() {
    Test.startTest();
    Map<String, String> labels = ReallocationSelector.getCountryLabelsByValue();
    Test.stopTest();

    Assert.isNotNull(labels);
    Assert.isFalse(
      labels.isEmpty(),
      'Expected at least one active country label'
    );
  }

  @IsTest
  static void testGetClientCount_NullOrEmptySaIds() {
    Test.startTest();
    Integer nullCount = ReallocationSelector.getCountClients(null, null);
    Integer emptyCount = ReallocationSelector.getCountClients(
      new List<Id>(),
      new ClientFilter()
    );
    Test.stopTest();

    Assert.areEqual(0, nullCount, 'Un saIds null doit retourner 0');
    Assert.areEqual(0, emptyCount, 'Un saIds vide doit retourner 0');
  }

  @IsTest
  static void testGetClientCount_WithFiltersAndSearch() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];
    Store__c paris = [SELECT Id FROM Store__c WHERE Name = 'Paris' LIMIT 1];

    ClientFilter filter = new ClientFilter();
    filter.segments = new List<String>{ 'Elite', 'GC' };
    filter.mainStoreIds = new List<Id>{ paris.Id };
    filter.clientCountries = new List<String>{ 'FRA' };
    filter.searchTerm = 'Client';

    Test.startTest();
    Integer countResult = ReallocationSelector.getCountClients(
      new List<Id>{ saParis.Id },
      filter
    );
    Test.stopTest();

    Assert.areEqual(
      2,
      countResult,
      'Doit compter uniquement Client 1 (Elite) et Client 2 (GC) de Sa Paris'
    );
  }
}
