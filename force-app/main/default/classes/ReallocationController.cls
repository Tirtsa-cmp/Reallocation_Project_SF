public with sharing class ReallocationController {
  @AuraEnabled(cacheable=true)
  public static List<ReallocationService.Option> getCountryOptions() {
    return ReallocationService.getCountryOptions();
  }

  @AuraEnabled(cacheable=true)
  public static List<ReallocationService.Option> getStoreOptions(
    List<String> countryCodes
  ) {
    return ReallocationService.getStoreOptions(countryCodes);
  }

  @AuraEnabled(cacheable=true)
  public static List<ReallocationService.Option> getSalesAssociateOptions(
    List<Id> storeIds
  ) {
    return ReallocationService.getSalesAssociateOptions(storeIds);
  }
  @AuraEnabled
  public static ReallocationService.ClientPage getClients(
    List<Id> saIds,
    ClientFilter filter,
    Id lastId
  ) {
    return ReallocationService.getClients(saIds, filter, lastId);
  }
  @AuraEnabled(cacheable=true)
  public static List<ReallocationService.Option> getSegmentOptions() {
    return ReallocationService.getSegmentOptions();
  }
  @AuraEnabled(cacheable=true)
  public static List<ReallocationService.Option> getClientStoreOptions(
    List<Id> saIds
  ) {
    return ReallocationService.getClientStoreOptions(saIds);
  }
  @AuraEnabled
  public static Integer countSelectedClients(
    List<Id> saIds,
    ClientFilter filter
  ) {
    try {
      return ReallocationService.countClients(saIds, filter);
    } catch (Exception e) {
      throw new AuraHandledException(e.getMessage());
    }
  }
}
