@IsTest
private class ReallocationServiceTest {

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
    static void getCountryOptionsReturnsNameAndCode() {
        List<ReallocationService.Option> options = ReallocationService.getCountryOptions();

        Assert.areEqual(2, options.size(), 'France and Japan only');
        Assert.areEqual('France', options[0].label, 'The label is the country name');
        Assert.areEqual('FRA', options[0].value, 'The value is the country code');
        Assert.areEqual('Japan', options[1].label, 'The label is the country name');
        Assert.areEqual('JPN', options[1].value, 'The value is the country code');
    }

    @IsTest
    static void getStoreOptionsReturnsNameAndId() {
        Store__c lyon = [SELECT Id FROM Store__c WHERE Name = 'Lyon'];
        Store__c paris = [SELECT Id FROM Store__c WHERE Name = 'Paris'];

        List<ReallocationService.Option> options = ReallocationService.getStoreOptions(new List<String>{ 'FRA' });

        Assert.areEqual(2, options.size(), 'Two French stores');
        Assert.areEqual('Lyon', options[0].label, 'Stores are sorted by name');
        Assert.areEqual(lyon.Id, (Id) options[0].value, 'The value is the store Id');
        Assert.areEqual('Paris', options[1].label, 'Stores are sorted by name');
        Assert.areEqual(paris.Id, (Id) options[1].value, 'The value is the store Id');
    }

    @IsTest
    static void getSalesAssociateOptionsReturnsNameAndId() {
        Store__c paris = [SELECT Id FROM Store__c WHERE Name = 'Paris'];
        User__c saParis = [SELECT Id FROM User__c WHERE Name = 'Sa Paris'];

        List<ReallocationService.Option> options = ReallocationService.getSalesAssociateOptions(new List<Id>{ paris.Id });

        Assert.areEqual(1, options.size(), 'One SA in Paris');
        Assert.areEqual('Sa Paris', options[0].label, 'The label is the SA name');
        Assert.areEqual(saParis.Id, (Id) options[0].value, 'The value is the SA Id');
    }

    @IsTest
    static void getStoreOptionsWithoutCountryReturnsNothing() {
        List<ReallocationService.Option> options = ReallocationService.getStoreOptions(new List<String>());

        Assert.isTrue(options.isEmpty(), 'No country, no store option');
    }

    @IsTest
    static void getSalesAssociateOptionsWithoutStoreReturnsNothing() {
        List<ReallocationService.Option> options = ReallocationService.getSalesAssociateOptions(new List<Id>());

        Assert.isTrue(options.isEmpty(), 'No store, no SA option');
    }
}
