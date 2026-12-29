public class ClientFilter {
  @AuraEnabled
  public List<String> segments { get; set; }
  @AuraEnabled
  public String searchTerm { get; set; }
  @AuraEnabled
  public List<String> clientCountries { get; set; }
  @AuraEnabled
  public List<Id> mainStoreIds { get; set; }
  @AuraEnabled
  public Boolean excludeRecentReallocations { get; set; }
  public ClientFilter() {
  }
}
