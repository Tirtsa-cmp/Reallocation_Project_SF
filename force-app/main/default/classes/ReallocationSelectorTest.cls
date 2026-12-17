@IsTest
private class ReallocationSelectorTest {

    @TestSetup
    static void setup() {
        List<Store__c> stores = new List<Store__c>{
            new Store__c(Name = 'Paris', Store_Code__c = 'T-PAR', Country__c = 'FRA', Zone__c = 'Europe'),
            new Store__c(Name = 'Lyon', Store_Code__c = 'T-LYO', Country__c = 'FRA', Zone__c = 'Europe'),
            new Store__c(Name = 'Tokyo', Store_Code__c = 'T-TYO', Country__c = 'JPN', Zone__c = 'Asia')
        };
        insert stores;

        insert new List<User__c>{
            new User__c(Name = 'Sa Paris', Store__c = stores[0].Id),
            new User__c(Name = 'Sa Lyon', Store__c = stores[1].Id),
            new User__c(Name = 'Sa Tokyo', Store__c = stores[2].Id)
        };
    }

    @IsTest
    static void getStoreCountriesReturnsEachCountryOnce() {
        List<String> countries = ReallocationSelector.getStoreCountries();

        Assert.areEqual(2, countries.size(), 'France and Japan only');
        Assert.areEqual('FRA', countries[0], 'Countries are sorted');
        Assert.areEqual('JPN', countries[1], 'Countries are sorted');
    }

    @IsTest
    static void getStoresFiltersByCountry() {
        List<Store__c> stores = ReallocationSelector.getStores(new List<String>{ 'FRA' });

        Assert.areEqual(2, stores.size(), 'Two French stores');
        Assert.areEqual('Lyon', stores[0].Name, 'Stores are sorted by name');
    }

    @IsTest
    static void getStoresWithoutCountryReturnsNothing() {
        Assert.isTrue(ReallocationSelector.getStores(new List<String>()).isEmpty(), 'No country, no store');
    }

    @IsTest
    static void getSalesAssociatesFiltersByStore() {
        Store__c paris = [SELECT Id FROM Store__c WHERE Name = 'Paris'];

        List<User__c> sas = ReallocationSelector.getSalesAssociates(new List<Id>{ paris.Id });

        Assert.areEqual(1, sas.size(), 'One SA in Paris');
        Assert.areEqual('Sa Paris', sas[0].Name, 'The Paris SA');
    }
}
