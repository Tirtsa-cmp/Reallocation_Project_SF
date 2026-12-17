/**
 * @description Business logic of the Reallocation module.
 * It turns the records returned by ReallocationSelector into options for the
 * multiselect component. It never runs a query itself.
 */
public with sharing class ReallocationService {

    /**
     * @description One choice in a multiselect: what is displayed (label)
     * and what is sent back when it is selected (value).
     */
    public class Option {
        @AuraEnabled public String label;
        @AuraEnabled public String value;

        public Option(String label, String value) {
            this.label = label;
            this.value = value;
        }
    }

    /**
     * @description Builds the country options.
     * The label is the country name read from the picklist; if the name is
     * unknown, the code is shown instead so that no country disappears.
     * @return One option per country that has a store
     */
    public static List<Option> getCountryOptions() {
        Map<String, String> countryNames = new Map<String, String>();
        for (PicklistEntry entry : Store__c.Country__c.getDescribe().getPicklistValues()) {
            countryNames.put(entry.getValue(), entry.getLabel());
        }

        List<Option> options = new List<Option>();
        for (String code : ReallocationSelector.getStoreCountries()) {
            String label = countryNames.containsKey(code) ? countryNames.get(code) : code;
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
}
