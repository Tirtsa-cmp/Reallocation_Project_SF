# Data model - Reallocation module
 
```mermaid
erDiagram
  Store__c ||--o{ User__c : "Store__c"
  Store__c ||--o{ Account : "Main_Store__c"
  User__c ||--o{ Account : "Main_SA__c"
  Account ||--o{ Reallocation_Request__c : "Client__c"
  User__c ||--o{ Reallocation_Request__c : "New_SA__c, Old_SA__c"
  Store__c ||--o{ Reallocation_Request__c : "New_Store__c, Old_Store__c"
  Store__c {
    text Name
    picklist Zone__c
    picklist Country__c
    text Store_Code__c "unique, external id"
  }
  User__c {
    text Name
    text Full_Name__c
    lookup Store__c FK
    formula Store_Code__c
  }
  Account {
    picklist Segment__c
    lookup Main_Store__c FK
    lookup Main_SA__c FK
  }
  Reallocation_Request__c {
    autonumber Name
    lookup Client__c FK
    lookup New_SA__c FK
    lookup Old_SA__c FK
    lookup New_Store__c FK
    lookup Old_Store__c FK
    picklist Status__c
  }
```
 
## Notes
 
- A line goes from the "one" side (store, SA, client) to the "many" side (records that reference it). The label is the lookup field name.
- `Account` is a Person Account: the fields above are added to the standard ones.
- `User__c` stands for the sales associates (SA), because the org has too few user licenses.
- `User__c.Store_Code__c` is a formula that reads the code of the linked store.
- `Reallocation_Request__c` keeps the history: client, old and new SA, old and new store, status.
 