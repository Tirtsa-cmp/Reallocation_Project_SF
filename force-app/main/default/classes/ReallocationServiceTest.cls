@IsTest
private class ReallocationServiceTest {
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
        LastName = 'Client Paris',
        Main_SA__c = sas[0].Id,
        Main_Store__c = stores[0].Id,
        Segment__c = 'Elite'
      ),
      new Account(
        RecordTypeId = personRecordTypeId,
        LastName = 'Client Sans Boutique',
        Main_SA__c = sas[0].Id,
        Main_Store__c = null,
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
  static void optionNoArgConstructorWorks() {
    ReallocationService.Option opt = new ReallocationService.Option();
    opt.label = 'France';
    opt.value = 'FRA';

    Assert.areEqual('France', opt.label, 'Label should be set');
    Assert.areEqual('FRA', opt.value, 'Value should be set');
  }
  @IsTest
  static void getCountryOptionsReturnsNameAndCode() {
    List<ReallocationService.Option> options = ReallocationService.getCountryOptions();

    Assert.areEqual(2, options.size(), 'France and Japan only');
    Assert.areEqual(
      'France',
      options[0].label,
      'The label is the country name'
    );
    Assert.areEqual('FRA', options[0].value, 'The value is the country code');
    Assert.areEqual('Japan', options[1].label, 'The label is the country name');
    Assert.areEqual('JPN', options[1].value, 'The value is the country code');
  }

  @IsTest
  static void getStoreOptionsReturnsNameAndId() {
    Store__c lyon = [SELECT Id FROM Store__c WHERE Name = 'Lyon'];
    Store__c paris = [SELECT Id FROM Store__c WHERE Name = 'Paris'];

    List<ReallocationService.Option> options = ReallocationService.getStoreOptions(
      new List<String>{ 'FRA' }
    );

    Assert.areEqual(2, options.size(), 'Two French stores');
    Assert.areEqual('Lyon', options[0].label, 'Stores are sorted by name');
    Assert.areEqual(
      lyon.Id,
      (Id) options[0].value,
      'The value is the store Id'
    );
    Assert.areEqual('Paris', options[1].label, 'Stores are sorted by name');
    Assert.areEqual(
      paris.Id,
      (Id) options[1].value,
      'The value is the store Id'
    );
  }

  @IsTest
  static void getSalesAssociateOptionsReturnsNameAndId() {
    Store__c paris = [SELECT Id FROM Store__c WHERE Name = 'Paris'];
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris'];

    List<ReallocationService.Option> options = ReallocationService.getSalesAssociateOptions(
      new List<Id>{ paris.Id }
    );

    Assert.areEqual(1, options.size(), 'One SA in Paris');
    Assert.areEqual('Sa Paris', options[0].label, 'The label is the SA name');
    Assert.areEqual(
      saParis.Id,
      (Id) options[0].value,
      'The value is the SA Id'
    );
  }

  @IsTest
  static void getStoreOptionsWithoutCountryReturnsNothing() {
    List<ReallocationService.Option> options = ReallocationService.getStoreOptions(
      new List<String>()
    );

    Assert.isTrue(options.isEmpty(), 'No country, no store option');
  }

  @IsTest
  static void getSalesAssociateOptionsWithoutStoreReturnsNothing() {
    List<ReallocationService.Option> options = ReallocationService.getSalesAssociateOptions(
      new List<Id>()
    );

    Assert.isTrue(options.isEmpty(), 'No store, no SA option');
  }

  @IsTest
  static void getClientsReturnsFlatRows() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];

    Test.startTest();
    ReallocationService.ClientPage page = ReallocationService.getClients(
      new List<Id>{ saParis.Id },
      null,
      null
    );
    Test.stopTest();

    Assert.areEqual(2, page.rows.size(), 'Two clients belong to Sa Paris');
    Assert.isFalse(page.hasMore, 'No extra page for two clients');
    for (ReallocationService.ClientRow row : page.rows) {
      Assert.isNotNull(row.id, 'ClientRow id must be populated');
      Assert.isNotNull(row.name, 'ClientRow name must be populated');
      Assert.areEqual(
        'Sa Paris',
        row.mainSaName,
        'Flat SA name must match Main_SA__r.Name'
      );
    }
  }

  @IsTest
  static void getClientsHandlesClientWithoutStore() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];

    Test.startTest();
    ReallocationService.ClientPage page = ReallocationService.getClients(
      new List<Id>{ saParis.Id },
      null,
      null
    );
    Test.stopTest();

    ReallocationService.ClientRow withoutStoreRow;
    for (ReallocationService.ClientRow row : page.rows) {
      if (row.mainStoreName == null) {
        withoutStoreRow = row;
        break;
      }
    }

    Assert.isNotNull(
      withoutStoreRow,
      'Client without store should still be returned'
    );
    Assert.isNull(
      withoutStoreRow.mainStoreName,
      'Safe navigation should leave mainStoreName null without throwing'
    );
  }

  @IsTest
  static void getClientsWithoutSaReturnsNothing() {
    Test.startTest();
    ReallocationService.ClientPage page = ReallocationService.getClients(
      new List<Id>(),
      null,
      null
    );
    Test.stopTest();

    Assert.isTrue(
      page.rows.isEmpty(),
      'Empty SA list should return no ClientRow'
    );
    Assert.isFalse(page.hasMore, 'Empty SA list should have hasMore = false');
  }
  @IsTest
  static void getClientsHasMoreTrueTruncatesToPageSize() {
    Store__c paris = [SELECT Id FROM Store__c WHERE Name = 'Paris' LIMIT 1];
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];
    Id personRtId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
      .get('PersonAccount')
      .getRecordTypeId();

    Integer totalToInsert = ReallocationService.PAGE_SIZE + 1;
    List<Account> bulkClients = new List<Account>();
    for (Integer i = 0; i < totalToInsert; i++) {
      bulkClients.add(
        new Account(
          RecordTypeId = personRtId,
          LastName = 'Bulk Client ' + i,
          Main_SA__c = saParis.Id,
          Main_Store__c = paris.Id,
          Segment__c = 'Elite'
        )
      );
    }
    insert bulkClients;

    Test.startTest();
    ReallocationService.ClientPage page = ReallocationService.getClients(
      new List<Id>{ saParis.Id },
      null,
      null
    );
    Test.stopTest();

    Assert.isTrue(
      page.hasMore,
      'hasMore must be true when PAGE_SIZE + 1 records exist'
    );
    Assert.areEqual(
      ReallocationService.PAGE_SIZE,
      page.rows.size(),
      'Rows must be truncated to PAGE_SIZE'
    );
  }

  @IsTest
  static void getClientsEmptySaReturnsEmptyPage() {
    ReallocationService.ClientPage page = ReallocationService.getClients(
      new List<Id>(),
      null,
      null
    );

    Assert.isFalse(page.hasMore, 'hasMore must be false when saIds is empty');
    Assert.areEqual(
      0,
      page.rows.size(),
      'Rows must be empty when saIds is empty'
    );
  }

  @IsTest
  static void clientPageConstructorsSetDefaultsAndGuards() {
    ReallocationService.ClientPage emptyPage = new ReallocationService.ClientPage();
    Assert.isNotNull(emptyPage.rows, 'Default rows list must not be null');
    Assert.isFalse(emptyPage.hasMore, 'Default hasMore must be false');

    ReallocationService.ClientPage guardedPage = new ReallocationService.ClientPage(
      null,
      null
    );
    Assert.isNotNull(guardedPage.rows, 'Guarded rows list must not be null');
    Assert.isFalse(guardedPage.hasMore, 'Guarded hasMore must be false');
  }
  @IsTest
  static void getSegmentOptionsReturnsPicklistValues() {
    List<ReallocationService.Option> options = ReallocationService.getSegmentOptions();
    Set<String> values = new Set<String>();
    for (ReallocationService.Option option : options) {
      values.add(option.value);
    }
    Assert.isTrue(values.contains('Super Elite'), 'Super Elite is a segment');
    Assert.isTrue(values.contains('Prospect'), 'Prospect is a segment');
    Assert.areEqual(options.size(), values.size(), 'No duplicate option');
  }
  @IsTest
  static void getClientsReturnsHasMoreWhenMoreRecordsExist() {
    Store__c paris = [SELECT Id FROM Store__c WHERE Name = 'Paris' LIMIT 1];
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];
    Id personRtId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
      .get('PersonAccount')
      .getRecordTypeId();

    Integer totalToInsert = ReallocationService.PAGE_SIZE + 5;
    List<Account> bulkClients = new List<Account>();
    for (Integer i = 0; i < totalToInsert; i++) {
      bulkClients.add(
        new Account(
          RecordTypeId = personRtId,
          LastName = 'Bulk Client ' + i,
          Main_SA__c = saParis.Id,
          Main_Store__c = paris.Id,
          Segment__c = 'Elite'
        )
      );
    }
    insert bulkClients;

    Test.startTest();
    ReallocationService.ClientPage page = ReallocationService.getClients(
      new List<Id>{ saParis.Id },
      null,
      null
    );
    Test.stopTest();

    Assert.isTrue(
      page.hasMore,
      'hasMore must be true when more records exist than PAGE_SIZE'
    );
  }
  // À ajouter dans ReallocationServiceTest

  private static void insertClientsForSaParis(Integer count) {
    Store__c paris = [SELECT Id FROM Store__c WHERE Name = 'Paris' LIMIT 1];
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];
    Id personRtId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
      .get('PersonAccount')
      .getRecordTypeId();

    List<Account> clients = new List<Account>();
    for (Integer i = 0; i < count; i++) {
      clients.add(
        new Account(
          RecordTypeId = personRtId,
          LastName = 'Bulk Client ' + i,
          Main_SA__c = saParis.Id,
          Main_Store__c = paris.Id,
          Segment__c = 'Elite'
        )
      );
    }
    insert clients;
  }
  @IsTest
  static void getClientsNullSaReturnsEmptyPage() {
    ReallocationService.ClientPage page = ReallocationService.getClients(
      null,
      null,
      null
    );

    Assert.isFalse(page.hasMore, 'hasMore must be false when saIds is null');
    Assert.areEqual(
      0,
      page.rows.size(),
      'Rows must be empty when saIds is null'
    );
  }

  @IsTest
  static void getClientsMapsAllClientRowFields() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];
    Store__c paris = [SELECT Id FROM Store__c WHERE Name = 'Paris' LIMIT 1];

    ReallocationService.ClientPage page = ReallocationService.getClients(
      new List<Id>{ saParis.Id },
      null,
      null
    );

    ReallocationService.ClientRow parisRow;
    for (ReallocationService.ClientRow row : page.rows) {
      if (row.mainStoreId == paris.Id) {
        parisRow = row;
        break;
      }
    }

    Assert.isNotNull(parisRow, 'Client Paris should be present');
    Assert.areEqual('Paris', parisRow.mainStoreName);
    Assert.areEqual(saParis.Id, parisRow.mainSaId);
    Assert.areEqual('Sa Paris', parisRow.mainSaName);
    Assert.areEqual('Elite', parisRow.segment);
  }
  @IsTest
  static void getClientsReturnsFirstPageWithHasMore() {
    Integer pageSize = ReallocationService.PAGE_SIZE;
    insertClientsForSaParis(pageSize + 5);
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];
    List<Account> allClients = [
      SELECT Id
      FROM Account
      WHERE Main_SA__c = :saParis.Id
      ORDER BY Id
    ];

    ReallocationService.ClientPage page = ReallocationService.getClients(
      new List<Id>{ saParis.Id },
      null,
      null
    );

    Assert.areEqual(pageSize, page.rows.size(), 'A full page is returned');
    Assert.isTrue(page.hasMore, 'More clients exist after the first page');
    Assert.areEqual(
      allClients[pageSize - 1].Id,
      page.rows[pageSize - 1].id,
      'The last row is the 50th client, not the extra one used to detect hasMore'
    );
  }

  @IsTest
  static void getClientsReturnsRemainingRowsOnLastPage() {
    Integer pageSize = ReallocationService.PAGE_SIZE;
    insertClientsForSaParis(pageSize + 5);
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];
    List<Account> allClients = [
      SELECT Id
      FROM Account
      WHERE Main_SA__c = :saParis.Id
      ORDER BY Id
    ];
    ReallocationService.ClientPage firstPage = ReallocationService.getClients(
      new List<Id>{ saParis.Id },
      null,
      null
    );

    ReallocationService.ClientPage lastPage = ReallocationService.getClients(
      new List<Id>{ saParis.Id },
      null,
      firstPage.rows[pageSize - 1].id
    );

    Assert.areEqual(
      allClients.size() - pageSize,
      lastPage.rows.size(),
      'The remaining clients are returned'
    );
    Assert.isFalse(lastPage.hasMore, 'Nothing is left after the last page');
    Assert.areEqual(
      allClients[pageSize].Id,
      lastPage.rows[0].id,
      'The last page starts right after the first page, without a gap or a duplicate'
    );
  }
  @IsTest
  static void getCountryLabelsReturnsActivePicklistLabels() {
    Test.startTest();
    Map<String, String> labels = ReallocationService.getCountryLabels();
    Test.stopTest();

    Assert.isNotNull(labels, 'Labels map should not be null');
    Assert.isFalse(
      labels.isEmpty(),
      'Expected at least one active country label'
    );
    for (String key : labels.keySet()) {
      Assert.isFalse(String.isBlank(key), 'Country key should not be blank');
      Assert.isFalse(
        String.isBlank(labels.get(key)),
        'Country label should not be blank'
      );
    }
  }

  @IsTest
  static void getClientStoreOptionsHandlesNullAndEmpty() {
    Test.startTest();
    List<ReallocationService.Option> fromNull = ReallocationService.getClientStoreOptions(
      null
    );
    List<ReallocationService.Option> fromEmpty = ReallocationService.getClientStoreOptions(
      new List<Id>()
    );
    Test.stopTest();

    Assert.isTrue(fromNull.isEmpty(), 'Expected empty list when saIds is null');
    Assert.isTrue(
      fromEmpty.isEmpty(),
      'Expected empty list when saIds is empty'
    );
  }

  @IsTest
  static void getClientStoreOptionsMapsStoreToOption() {
    User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris' LIMIT 1];
    Store__c paris = [
      SELECT Id, Name
      FROM Store__c
      WHERE Name = 'Paris'
      LIMIT 1
    ];

    Test.startTest();
    List<ReallocationService.Option> options = ReallocationService.getClientStoreOptions(
      new List<Id>{ saParis.Id }
    );
    Test.stopTest();

    Assert.isFalse(options.isEmpty(), 'Expected at least one option');
    Boolean foundParis = false;
    for (ReallocationService.Option opt : options) {
      if (opt.value == (String) paris.Id) {
        foundParis = true;
        Assert.areEqual(paris.Name, opt.label);
      }
    }
    Assert.isTrue(foundParis, 'Expected Paris to be mapped in options');
  }
  @IsTest
  static void testCountClients_EmptyInputReturnsZero() {
    Test.startTest();
    Integer result = ReallocationService.countClients(new List<Id>(), null);
    Test.stopTest();

    Assert.areEqual(0, result, 'Sans SA, le service doit retourner 0');
  }

  @IsTest
  static void testCountClients_MatchesSelector() {
    Map<Id, Account> idMap = new Map<Id, Account>([SELECT Id FROM Account]);
    List<Id> saIds = new List<Id>(idMap.keySet());
    ClientFilter filter = new ClientFilter();

    Test.startTest();
    Integer serviceCount = ReallocationService.countClients(saIds, filter);
    Integer selectorCount = ReallocationSelector.getCountClients(saIds, filter);
    Test.stopTest();

    Assert.areEqual(
      selectorCount,
      serviceCount,
      'Le service doit refléter le sélecteur'
    );
  }
}
