// Demo data for the Reallocation module.
// Re-runnable: it deletes the previous demo data, then recreates everything.
// Run: sf apex run --file scripts/apex/createTestData.apex --target-org <org-alias>

final String MARKER = 'reallocation-demo-data';
final Integer SA_PER_STORE = 4;
final Set<String> FLAGSHIPS = new Set<String>{'PAR01', 'LON01', 'NYC01', 'TYO01'};
final Integer CLIENT_COUNT = 500;
final Integer BIG_SA_COUNT = 5;
final Integer BIG_PORTFOLIO = 60;

// Code | Name | Country (ISO 3) | Zone
String[] storeRows = new String[]{
    'PAR01|Paris Champs-Elysees|FRA|Europe',
    'PAR02|Paris Saint-Honore|FRA|Europe',
    'CEQ01|Cannes La Croisette|FRA|Europe',
    'LON01|London Bond Street|GBR|Europe',
    'LON02|London Knightsbridge|GBR|Europe',
    'MIL01|Milan Via Montenapoleone|ITA|Europe',
    'ROM01|Rome Via Condotti|ITA|Europe',
    'MAD01|Madrid Serrano|ESP|Europe',
    'BCN01|Barcelona Passeig de Gracia|ESP|Europe',
    'BER01|Berlin Kurfuerstendamm|DEU|Europe',
    'MUC01|Munich Maximilianstrasse|DEU|Europe',
    'GVA01|Geneva Rue du Rhone|CHE|Europe',
    'ZRH01|Zurich Bahnhofstrasse|CHE|Europe',
    'MCM01|Monte-Carlo Casino Square|MCO|Europe',
    'AMS01|Amsterdam PC Hooftstraat|NLD|Europe',
    'SHA01|Shanghai Nanjing Road|CHN|Asia',
    'BJS01|Beijing Sanlitun|CHN|Asia',
    'CTU01|Chengdu Taikoo Li|CHN|Asia',
    'SZX01|Shenzhen Futian|CHN|Asia',
    'HKG01|Hong Kong Canton Road|HKG|Asia',
    'MFM01|Macao Cotai|MAC|Asia',
    'TYO01|Tokyo Ginza|JPN|Asia',
    'OSA01|Osaka Shinsaibashi|JPN|Asia',
    'SEL01|Seoul Cheongdam|KOR|Asia',
    'SIN01|Singapore Orchard Road|SGP|Asia',
    'BKK01|Bangkok Siam|THA|Asia',
    'DEL01|New Delhi Chanakyapuri|IND|Asia',
    'DXB01|Dubai Downtown|ARE|Asia',
    'RUH01|Riyadh Olaya|SAU|Asia',
    'DOH01|Doha West Bay|QAT|Asia',
    'TLV01|Tel Aviv Dizengoff|ISR|Asia',
    'IST01|Istanbul Nisantasi|TUR|Asia',
    'NYC01|New York Fifth Avenue|USA|Americas',
    'LAX01|Beverly Hills Rodeo Drive|USA|Americas',
    'MIA01|Miami Design District|USA|Americas',
    'LAS01|Las Vegas Strip|USA|Americas',
    'YTO01|Toronto Yorkville|CAN|Americas',
    'YVR01|Vancouver Alberni Street|CAN|Americas',
    'MEX01|Mexico City Polanco|MEX|Americas',
    'SAO01|Sao Paulo Jardins|BRA|Americas',
    'BUE01|Buenos Aires Recoleta|ARG|Americas',
    'SCL01|Santiago Alonso de Cordova|CHL|Americas',
    'JNB01|Johannesburg Sandton|ZAF|Africa',
    'CAI01|Cairo Zamalek|EGY|Africa',
    'CMN01|Casablanca Morocco Mall|MAR|Africa',
    'LOS01|Lagos Victoria Island|NGA|Africa',
    'SYD01|Sydney Pitt Street|AUS|Oceania',
    'MEL01|Melbourne Collins Street|AUS|Oceania',
    'AKL01|Auckland Britomart|NZL|Oceania'
};

// 27 first names and 26 last names: coprime sizes, so 702 unique combinations
String[] firstNames = new String[]{
    'Emma', 'Liam', 'Sofia', 'Noah', 'Mia', 'Lucas', 'Yuki', 'Hiro', 'Mei',
    'Wei', 'Priya', 'Arjun', 'Layla', 'Omar', 'Amara', 'Kofi', 'Chloe', 'Hugo',
    'Isabella', 'Mateo', 'Elena', 'Marco', 'Anya', 'Daniel', 'Ingrid', 'Nina', 'Tariq'
};
String[] lastNames = new String[]{
    'Martin', 'Rossi', 'Silva', 'Tanaka', 'Kim', 'Nguyen', 'Patel', 'Khan', 'Haddad',
    'Okafor', 'Mensah', 'Dubois', 'Bernard', 'Garcia', 'Fernandez', 'Schmidt', 'Muller',
    'Johansson', 'Cohen', 'Levi', 'Santos', 'Costa', 'Lopez', 'Moreau', 'Kowalski', 'Hansen'
};

// Share of each segment, out of 100 clients
String[] segmentNames = new String[]{'Super Elite', 'Elite', 'VVIC', 'VIC', 'VGC', 'GC', 'Prospect', 'Inactive'};
Integer[] segmentShare = new Integer[]{2, 5, 5, 8, 10, 15, 30, 25};

// 1. Remove the previous demo data
delete [SELECT Id FROM Reallocation_Request__c];
delete [SELECT Id FROM Account WHERE Main_SA__c != null];
delete [SELECT Id FROM User__c];
delete [SELECT Id FROM Store__c];

// 2. Stores
List<Store__c> stores = new List<Store__c>();
for (String row : storeRows) {
    String[] p = row.split('\\|');
    stores.add(new Store__c(Store_Code__c = p[0], Name = p[1], Country__c = p[2], Zone__c = p[3]));
}
insert stores;

// 3. Sales associates
List<User__c> sas = new List<User__c>();
for (Store__c store : stores) {
    Integer count = SA_PER_STORE + (FLAGSHIPS.contains(store.Store_Code__c) ? 1 : 0);
    for (Integer k = 0; k < count; k++) {
        Integer idx = sas.size();
        String fullName = firstNames[Math.mod(idx, firstNames.size())] + ' ' + lastNames[Math.mod(idx, lastNames.size())];
        sas.add(new User__c(Name = fullName, Full_Name__c = fullName, Store__c = store.Id));
    }
}
insert sas;

// 4. Portfolio size per SA: a few large portfolios, one or two clients for the others
Integer[] portfolio = new Integer[sas.size()];
Integer assigned = 0;
for (Integer i = 0; i < sas.size(); i++) {
    portfolio[i] = (i < BIG_SA_COUNT) ? BIG_PORTFOLIO : 1;
    assigned += portfolio[i];
}
Integer next = BIG_SA_COUNT;
while (assigned < CLIENT_COUNT) {
    portfolio[next] += 1;
    assigned++;
    next++;
    if (next == sas.size()) {
        next = BIG_SA_COUNT;
    }
}

// 5. Clients (Person Accounts)
Id personRecordType = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName().get('PersonAccount').getRecordTypeId();
List<String> segmentPool = new List<String>();
for (Integer i = 0; i < segmentNames.size(); i++) {
    for (Integer n = 0; n < segmentShare[i]; n++) {
        segmentPool.add(segmentNames[i]);
    }
}

List<Account> clients = new List<Account>();
for (Integer i = 0; i < sas.size(); i++) {
    for (Integer n = 0; n < portfolio[i]; n++) {
        Integer idx = clients.size();
        clients.add(new Account(
            RecordTypeId = personRecordType,
            FirstName = firstNames[Math.mod(idx + 200, firstNames.size())],
            LastName = lastNames[Math.mod(idx + 200, lastNames.size())],
            Segment__c = segmentPool[Math.mod(idx * 37, segmentPool.size())],
            Main_SA__c = sas[i].Id,
            Main_Store__c = sas[i].Store__c,
            Description = MARKER
        ));
    }
}
insert clients;

System.debug(stores.size() + ' stores, ' + sas.size() + ' SAs, ' + clients.size() + ' clients created');
