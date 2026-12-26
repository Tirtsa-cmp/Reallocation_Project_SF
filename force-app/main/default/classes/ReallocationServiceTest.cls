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
}
