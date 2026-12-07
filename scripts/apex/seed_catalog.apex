// Seeds Product_Service_Catalog__c with common generator issues for every GenWatt product.
// Safe to re-run: skips products that already have catalog rows.
List<List<String>> entries = new List<List<String>>{
    // Area, Issue, Recommended service, Visual cues
    new List<String>{'Fuel System', 'Fuel leak', 'Fuel line and seal replacement', 'Wet patches, drips or stains under or around the fuel tank, lines or injectors; fuel puddles.'},
    new List<String>{'Engine', 'Engine overheating', 'Cooling system inspection and flush', 'Discolored or scorched engine parts, melted components, coolant residue, smoke marks.'},
    new List<String>{'Exhaust', 'Excessive smoke / soot', 'Combustion tuning and injector cleaning', 'Black soot around the exhaust outlet, heavy carbon deposits, smoke stains.'},
    new List<String>{'Electrical Panel', 'Burnt or damaged wiring', 'Electrical panel repair and rewiring', 'Melted insulation, scorch marks, exposed or frayed wires, damaged connectors in the control panel.'},
    new List<String>{'Control Panel', 'Display or controller fault', 'Controller diagnostics and replacement', 'Blank, cracked or error-showing display; warning lights; broken buttons.'},
    new List<String>{'Battery', 'Battery corrosion or failure', 'Battery replacement', 'White/green corrosion on terminals, swollen or cracked battery case.'},
    new List<String>{'Enclosure', 'Physical damage to housing', 'Enclosure panel repair', 'Dents, cracks, broken doors or panels, rust holes on the generator housing.'},
    new List<String>{'Cooling System', 'Radiator or coolant leak', 'Radiator repair and coolant refill', 'Green/orange fluid residue, damaged radiator fins, leaking hoses.'}
};
List<Product2> products = [SELECT Id, Name FROM Product2 WHERE Name LIKE 'GenWatt%'];
Set<Id> seeded = new Set<Id>();
for (Product_Service_Catalog__c c : [SELECT Product__c FROM Product_Service_Catalog__c]) seeded.add(c.Product__c);
List<Product_Service_Catalog__c> rows = new List<Product_Service_Catalog__c>();
for (Product2 p : products) {
    if (seeded.contains(p.Id)) continue;
    for (List<String> e : entries) {
        rows.add(new Product_Service_Catalog__c(Product__c = p.Id, Area__c = e[0], Issue__c = e[1], Recommended_Service__c = e[2], Issue_Description__c = e[3]));
    }
}
insert rows;
System.debug('Inserted catalog rows: ' + rows.size());
