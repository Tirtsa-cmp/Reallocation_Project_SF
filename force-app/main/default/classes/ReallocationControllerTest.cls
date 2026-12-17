@IsTest
private class ReallocationControllerTest {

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
    static void getCountryOptionsReturnsServiceOptions() {
        List<ReallocationService.Option> options = ReallocationController.getCountryOptions();

        Assert.areEqual(2, options.size(), 'France and Japan only');
        Assert.areEqual('France', options[0].label, 'The first option is France');
    }

    @IsTest
    static void getStoreOptionsReturnsServiceOptions() {
        List<ReallocationService.Option> options = ReallocationController.getStoreOptions(new List<String>{ 'FRA' });

        Assert.areEqual(2, options.size(), 'Two French stores');
        Assert.areEqual('Lyon', options[0].label, 'Stores are sorted by name');
    }

    @IsTest
    static void getSalesAssociateOptionsReturnsServiceOptions() {
        Store__c paris = [SELECT Id FROM Store__c WHERE Name = 'Paris'];

        List<ReallocationService.Option> options = ReallocationController.getSalesAssociateOptions(new List<Id>{ paris.Id });

        Assert.areEqual(1, options.size(), 'One SA in Paris');
        Assert.areEqual('Sa Paris', options[0].label, 'The label is the SA name');
    }
}
