/**
 * @description Business logic of the Reallocation module.
 * It turns the records returned by ReallocationSelector into options or rows
 * for LWC components. It never runs a query itself.
 */
public with sharing class ReallocationService {
  @TestVisible
  private static final Integer PAGE_SIZE = 50;
  /**
   * @description One choice in a multiselect: what is displayed (label)
   * and what is sent back when it is selected (value).
   */
  public class Option {
    @AuraEnabled
    public String label { get; set; }
    @AuraEnabled
    public String value { get; set; }

    public Option() {
    }

    public Option(String label, String value) {
      this.label = label;
      this.value = value;
    }
  }

  public class ClientRow {
    @AuraEnabled
    public Id id;
    @AuraEnabled
    public String name;
    @AuraEnabled
    public String segment;
    @AuraEnabled
    public String mainStoreName;
    @AuraEnabled
    public String mainSaName;
    @AuraEnabled
    public Id mainSaId;
    @AuraEnabled
    public Id mainStoreId;
    @AuraEnabled
    public Decimal last12MonthsSpend;
    @AuraEnabled
    public Decimal lifetimeSpend;
    @AuraEnabled
    public String nationality;
    public ClientRow() {
    }
  }
  public class ClientPage {
    @AuraEnabled
    public List<ClientRow> rows { get; set; }
    @AuraEnabled
    public Boolean hasMore { get; set; }
    public ClientPage() {
      this.rows = new List<ClientRow>();
      this.hasMore = false;
    }

    public ClientPage(List<ClientRow> rows, Boolean hasMore) {
      this.rows = (rows == null) ? new List<ClientRow>() : rows;
      this.hasMore = (hasMore == null) ? false : hasMore;
    }
  }
  public static ClientPage getClients(
    List<Id> saIds,
    ClientFilter filter,
    Id lastId
  ) {
    if (saIds == null || saIds.isEmpty()) {
      return new ClientPage(new List<ClientRow>(), false);
    }

    List<Account> records = ReallocationSelector.getClients(
      saIds,
      filter,
      lastId,
      PAGE_SIZE + 1
    );
    Boolean hasMore = records.size() > PAGE_SIZE;

    if (hasMore) {
      records.remove(records.size() - 1);
    }

    List<ClientRow> rows = new List<ClientRow>();
    for (Account acc : records) {
      ClientRow row = new ClientRow();
      row.id = acc.Id;
      row.name = acc.Name;
      row.segment = acc.Segment__c;
      row.mainStoreId = acc.Main_Store__c;
      row.mainStoreName = acc.Main_Store__r?.Name;
      row.mainSaId = acc.Main_SA__c;
      row.mainSaName = acc.Main_SA__r?.Name;
      row.last12MonthsSpend = acc.Last_12_Months_Spend__c;
      row.lifetimeSpend = acc.Lifetime_Spend__c;
      row.nationality = acc.Nationality__c;
      rows.add(row);
    }

    return new ClientPage(rows, hasMore);
  }

  /**
   * @description Builds the country options.
   * The label is the country name read from the picklist; if the name is
   * unknown, the code is shown instead so that no country disappears.
   * @return One option per country that has a store
   */
  public static List<Option> getCountryOptions() {
    Map<String, String> countryNames = new Map<String, String>();
    for (
      PicklistEntry entry : Store__c.Country__c.getDescribe()
        .getPicklistValues()
    ) {
      countryNames.put(entry.getValue(), entry.getLabel());
    }

    List<Option> options = new List<Option>();
    for (String code : ReallocationSelector.getStoreCountries()) {
      String label = countryNames.containsKey(code)
        ? countryNames.get(code)
        : code;
      options.add(new Option(label, code));
    }
    return options;
  }

  /**
   * @description Builds the store options for the selected countries.
   * @param countryCodes Country codes (ISO 3); an empty list returns no option
   * @return One option per store: label is the store name, value is its Id
   */
  public static List<Option> getStoreOptions(List<String> countryCodes) {
    List<Option> options = new List<Option>();
    for (Store__c store : ReallocationSelector.getStores(countryCodes)) {
      options.add(new Option(store.Name, store.Id));
    }
    return options;
  }

  /**
   * @description Builds the sales associate options for the selected stores.
   * The label is the Name field of the SA.
   * @param storeIds Ids of the stores; an empty list returns no option
   * @return One option per SA: label is the SA name, value is its Id
   */
  public static List<Option> getSalesAssociateOptions(List<Id> storeIds) {
    List<Option> options = new List<Option>();
    for (User__c sa : ReallocationSelector.getSalesAssociates(storeIds)) {
      options.add(new Option(sa.Name, sa.Id));
    }
    return options;
  }
  public static List<Option> getSegmentOptions() {
    List<Option> options = new List<Option>();
    for (
      PicklistEntry entry : Account.Segment__c.getDescribe().getPicklistValues()
    ) {
      options.add(new Option(entry.getLabel(), entry.getValue()));
    }
    return options;
  }

  public static Map<String, String> getCountryLabels() {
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

  public static List<Option> getClientStoreOptions(List<Id> saIds) {
    List<Option> options = new List<Option>();
    if (saIds == null || saIds.isEmpty()) {
      return options;
    }

    for (Store__c store : ReallocationSelector.getClientStores(saIds)) {
      options.add(new Option(store.Name, (String) store.Id));
    }
    return options;
  }
  public static Integer countClients(List<Id> saIds, ClientFilter filter) {
    List<Option> options = new List<Option>();
    if (saIds == null || saIds.isEmpty()) {
      return 0;
    }
    return ReallocationSelector.getCountClients(saIds, filter);
  }
}
