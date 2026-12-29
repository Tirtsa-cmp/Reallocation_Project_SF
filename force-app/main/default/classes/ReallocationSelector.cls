/**
 * @description All SOQL queries of the Reallocation module.
 * Queries run in user mode, so object and field permissions are enforced.
 * This class only reads data: business rules live in ReallocationService.
 */
public with sharing class ReallocationSelector {
  private static final Integer EXCLUSION_DAYS = 3;
  /**
   * @description Lists the countries that have at least one store.
   * GROUP BY is the SOQL way to get each country only once (there is no DISTINCT).
   * @return Country codes (ISO 3), sorted alphabetically
   */
  public static List<String> getStoreCountries() {
    List<String> countries = new List<String>();
    for (AggregateResult row : [
      SELECT Country__c
      FROM Store__c
      WHERE Country__c != NULL
      WITH USER_MODE
      GROUP BY Country__c
      ORDER BY Country__c
    ]) {
      countries.add((String) row.get('Country__c'));
    }
    return countries;
  }

  /**
   * @description Finds the stores located in the given countries.
   * @param countryCodes Country codes (ISO 3); an empty list returns no store
   * @return Stores sorted by name
   */
  public static List<Store__c> getStores(List<String> countryCodes) {
    return [
      SELECT Id, Name, Country__c
      FROM Store__c
      WHERE Country__c IN :countryCodes
      WITH USER_MODE
      ORDER BY Name
    ];
  }

  /**
   * @description Finds the sales associates (SA) working in the given stores.
   * The store name is read through the lookup (Store__r) to avoid a second query.
   * @param storeIds Ids of the stores; an empty list returns no SA
   * @return Sales associates sorted by name
   */
  public static List<User__c> getSalesAssociates(List<Id> storeIds) {
    return [
      SELECT Id, Name, Store__c, Store__r.Name
      FROM User__c
      WHERE Store__c IN :storeIds
      WITH USER_MODE
      ORDER BY Name
    ];
  }

  public static List<Account> getClients(
    List<Id> saIds,
    ClientFilter filter,
    Id lastId,
    Integer pageSize
  ) {
    if (saIds == null || saIds.isEmpty()) {
      return new List<Account>();
    }

    if (pageSize == null || pageSize <= 0) {
      throw new IllegalArgumentException('pageSize must be a positive integer');
    }

    Map<String, Object> binds = new Map<String, Object>{
      'pageSize' => pageSize
    };
    String whereClause = buildWhere(saIds, filter, binds);
    if (lastId != null) {
      whereClause +=
        (String.isBlank(whereClause) ? '' : ' AND ') + 'Id > :lastId';
      binds.put('lastId', lastId);
    }

    String query =
      'SELECT Id, Name, Segment__c, ' +
      'Main_SA__c, Main_SA__r.Name, ' +
      'Main_Store__c, Main_Store__r.Name,Main_Store__r.Country__c, ' +
      'Last_12_Months_Spend__c, Lifetime_Spend__c, Nationality__c ' +
      'FROM Account ' +
      'WHERE ' +
      whereClause +
      ' ' +
      'ORDER BY Id ASC ' +
      'LIMIT :pageSize';

    return Database.queryWithBinds(query, binds, AccessLevel.USER_MODE);
  }

  private static String escapeLike(String value) {
    if (String.isEmpty(value)) {
      return value;
    }
    return value.replace('\\', '\\\\').replace('%', '\\%').replace('_', '\\_');
  }

  private static Id tryParseId(String value) {
    if (String.isBlank(value)) {
      return null;
    }
    try {
      return Id.valueOf(value);
    } catch (Exception e) {
      return null;
    }
  }

  public static List<Store__c> getClientStores(List<Id> saIds) {
    if (saIds == null || saIds.isEmpty()) {
      return new List<Store__c>();
    }
    return [
      SELECT Id, Name
      FROM Store__c
      WHERE
        Id IN (
          SELECT Main_Store__c
          FROM Account
          WHERE Main_SA__c IN :saIds
        )
      WITH USER_MODE
      ORDER BY Name
    ];
  }

  public static List<Schema.PicklistEntry> getSegmentPicklistEntries() {
    List<Schema.PicklistEntry> entries = new List<Schema.PicklistEntry>();
    for (
      Schema.PicklistEntry entry : Account.Segment__c.getDescribe()
        .getPicklistValues()
    ) {
      if (entry.isActive()) {
        entries.add(entry);
      }
    }
    return entries;
  }

  public static Map<String, String> getCountryLabelsByValue() {
    Map<String, String> labelsByValue = new Map<String, String>();
    for (
      Schema.PicklistEntry entry : Store__c.Country__c.getDescribe()
        .getPicklistValues()
    ) {
      if (entry.isActive()) {
        labelsByValue.put(entry.getValue(), entry.getLabel());
      }
    }
    return labelsByValue;
  }
  private static Boolean hasValues(List<Object> values) {
    return (values != null && !values.isEmpty());
  }
  private static String buildWhere(
    List<Id> saIds,
    ClientFilter filter,
    Map<String, Object> binds
  ) {
    List<String> conditions = new List<String>{ 'Main_SA__c IN :saIds' };
    binds.put('saIds', saIds);
    if (filter == null) {
      filter = new ClientFilter();
    }
    if (hasValues(filter.segments)) {
      conditions.add('Segment__c IN :segments');
      binds.put('segments', filter.segments);
    }

    if (hasValues(filter.clientCountries)) {
      conditions.add('Main_Store__r.Country__c IN :clientCountries');
      binds.put('clientCountries', filter.clientCountries);
    }

    if (hasValues(filter.mainStoreIds)) {
      conditions.add('Main_Store__c IN :mainStoreIds');
      binds.put('mainStoreIds', filter.mainStoreIds);
    }

    if (filter?.excludeRecentReallocations == true) {
      conditions.add(
        'Id NOT IN (SELECT Client__c FROM Reallocation_Request__c ' +
        'WHERE CreatedDate >= :cutoff AND Status__c = \'Completed\')'
      );
      binds.put('cutoff', System.now().addDays(-EXCLUSION_DAYS));
    }

    if (filter != null && String.isNotBlank(filter.searchTerm)) {
      String cleaned = filter.searchTerm.trim();
      String escaped = escapeLike(cleaned);
      String likeTerm = '%' + escaped + '%';
      String searchCondition = 'Name LIKE :likeTerm';
      binds.put('likeTerm', likeTerm);

      Id exactId = tryParseId(cleaned);
      if (exactId != null) {
        searchCondition += ' OR Id = :exactId';
        binds.put('exactId', exactId);
      }
      conditions.add('(' + searchCondition + ')');
    }

    return String.join(conditions, ' AND ');
  }
  public static Integer getCountClients(List<Id> saIds, ClientFilter filter) {
    if (saIds == null || saIds.isEmpty()) {
      return 0;
    }

    List<String> conditions = new List<String>{ 'User__c IN :saIds' };

    List<String> segments = filter != null ? filter.segments : null;
    List<String> stores = filter != null ? filter.mainStoreIds : null;
    List<String> countries = filter != null ? filter.clientCountries : null;
    String searchTerm = filter != null ? filter.searchTerm : null;
    Boolean excludeRecentReallocations = filter != null
      ? filter.excludeRecentReallocations
      : false;

    String searchPattern = String.isNotBlank(searchTerm)
      ? '%' + String.escapeSingleQuotes(searchTerm.trim()) + '%'
      : null;

    Date cutoffDate = Date.today().addDays(-30);

    if (segments != null && !segments.isEmpty()) {
      conditions.add('Segment__c IN :segments');
    }
    if (stores != null && !stores.isEmpty()) {
      conditions.add('Store__c IN :stores');
    }
    if (countries != null && !countries.isEmpty()) {
      conditions.add('Country__c IN :countries');
    }
    if (excludeRecentReallocations == true) {
      conditions.add(
        '(Last_Reallocation_Date__c = null OR Last_Reallocation_Date__c < :cutoffDate)'
      );
    }
    if (searchPattern != null) {
      conditions.add(
        '(Name LIKE :searchPattern OR Email__c LIKE :searchPattern)'
      );
    }

    String query =
      'SELECT COUNT() FROM Account__c WHERE ' +
      String.join(conditions, ' AND ');
    return Database.countQuery(query, AccessLevel.USER_MODE);
  }
}
