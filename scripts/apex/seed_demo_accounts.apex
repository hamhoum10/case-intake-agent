// Fictional demo customers for the Product Case Intake presentation. Safe to re-run.
Map<String, List<String>> customers = new Map<String, List<String>>{
    'Harborview Logistics (Demo)'   => new List<String>{ 'Maya', 'Lindqvist', 'Facilities Manager' },
    'Riverside Medical Center (Demo)' => new List<String>{ 'Daniel', 'Okafor', 'Head of Engineering' },
    'Summit Data Park (Demo)'       => new List<String>{ 'Priya', 'Raman', 'Operations Lead' },
    'Lakeshore Cold Storage (Demo)' => new List<String>{ 'Tom', 'Becker', 'Plant Supervisor' },
    'Northfield School District (Demo)' => new List<String>{ 'Ana', 'Morales', 'Maintenance Director' }
};
Set<String> existing = new Set<String>();
for (Account a : [SELECT Name FROM Account WHERE Name IN :customers.keySet()]) existing.add(a.Name);
List<Account> accounts = new List<Account>();
for (String name : customers.keySet()) {
    if (!existing.contains(name)) accounts.add(new Account(Name = name, Type = 'Customer - Direct', Industry = 'Energy'));
}
insert accounts;
List<Contact> contacts = new List<Contact>();
for (Account a : accounts) {
    List<String> c = customers.get(a.Name);
    contacts.add(new Contact(AccountId = a.Id, FirstName = c[0], LastName = c[1], Title = c[2],
        Email = c[0].toLowerCase() + '.' + c[1].toLowerCase() + '@example.com'));
}
insert contacts;
System.debug('Accounts: ' + accounts.size() + ' Contacts: ' + contacts.size());
