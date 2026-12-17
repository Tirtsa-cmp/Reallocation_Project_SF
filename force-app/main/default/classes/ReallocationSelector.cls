/**
 * All SOQL queries of the Reallocation module.
 * Queries run in user mode, so field and object permissions are enforced.
 */
public with sharing class ReallocationSelector {

    /** Country codes (ISO 3) that have at least one store. */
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



    /** Stores located in the given countries. */
    public static List<Store__c> getStores(List<String> countryCodes) {
        return [
            SELECT Id, Name, Country__c
            FROM Store__c
            WHERE Country__c IN :countryCodes
            WITH USER_MODE
            ORDER BY Name
        ];
    }

    /** Sales associates working in the given stores. */
    public static List<User__c> getSalesAssociates(List<Id> storeIds) {
        return [
            SELECT Id, Name, Full_Name__c, Store__c, Store__r.Name
            FROM User__c
            WHERE Store__c IN :storeIds
            WITH USER_MODE
            ORDER BY Name
        ];
    }
}
