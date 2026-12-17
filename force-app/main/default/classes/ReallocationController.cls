public with sharing class ReallocationController {
    
    @AuraEnabled(cacheable=true)
    public static List<ReallocationService.Option> getCountryOptions() {
        return ReallocationService.getCountryOptions();
    }
    
    @AuraEnabled(cacheable=true)
    public static List<ReallocationService.Option> getStoreOptions(List<String> countryCodes) {
        return ReallocationService.getStoreOptions(countryCodes);
    }
    
    @AuraEnabled(cacheable=true)
    public static List<ReallocationService.Option> getSalesAssociateOptions(List<Id> storeIds) {
        return ReallocationService.getSalesAssociateOptions(storeIds);
    }
}