/**
 * @description All SOQL queries of the Reallocation module.
 * Queries run in user mode, so object and field permissions are enforced.
 * This class only reads data: business rules live in ReallocationService.
 */

public with sharing class ReallocationSelector {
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
    Id lastId,
    Integer pageSize
  ) {
    if (saIds == null || saIds.isEmpty()) {
      return new List<Account>();
    }
    Integer effectiveLimit = (pageSize == null ||
      pageSize <= 0)
      ? ReallocationService.PAGE_SIZE
      : pageSize;

    if (lastId == null) {
      return [
        SELECT
          Id,
          Name,
          Segment__c,
          Main_SA__r.Name,
          Main_Store__r.Name,
          Last_12_Months_Spend__c,
          Lifetime_Spend__c,
          Nationality__c
        FROM Account
        WHERE Main_SA__c IN :saIds
        WITH USER_MODE
        ORDER BY Id ASC
        LIMIT :effectiveLimit
      ];
    }

    return [
      SELECT
        Id,
        Name,
        Segment__c,
        Main_SA__r.Name,
        Main_Store__r.Name,
        Last_12_Months_Spend__c,
        Lifetime_Spend__c,
        Nationality__c
      FROM Account
      WHERE Main_SA__c IN :saIds AND Id > :lastId
      WITH USER_MODE
      ORDER BY Id ASC
      LIMIT :effectiveLimit
    ];
  }
}
