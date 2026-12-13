// Creates the wholesaler demo company, contact and Experience Cloud user, one step per run
// (Salesforce does not allow user and record changes in the same transaction).
// Run it until it prints "DONE".
String domain = '.' + UserInfo.getOrganizationId().left(15).toLowerCase() + '@caseintake.demo';
String username = 'wholesaler' + domain;
User admin = [SELECT Id, UserRoleId FROM User WHERE Id = :UserInfo.getUserId()];
List<Account> accts = [SELECT Id FROM Account WHERE Name = 'Northwind Wholesale Boutiques' LIMIT 1];
List<User> users = [SELECT Id FROM User WHERE Username = :username];

if (admin.UserRoleId == null) {
    // Step 1: site users need the account owner to have a role.
    admin.UserRoleId = [SELECT Id FROM UserRole WHERE Name = 'CEO' LIMIT 1].Id;
    update admin;
    System.debug('STEP role set on admin; run again');
} else if (accts.isEmpty()) {
    // Step 2: the wholesaler company and its contact.
    Account a = new Account(Name = 'Northwind Wholesale Boutiques', OwnerId = admin.Id, Type = 'Customer - Channel');
    insert a;
    insert new Contact(FirstName = 'Wanda', LastName = 'Wholesaler', AccountId = a.Id, Email = UserInfo.getUserEmail());
    System.debug('STEP account ' + a.Id + ' and contact created; run again');
} else if (users.isEmpty()) {
    // Step 3: the Experience Cloud user with the Wholesaler permission set.
    Contact c = [SELECT Id FROM Contact WHERE AccountId = :accts[0].Id AND LastName = 'Wholesaler' LIMIT 1];
    User u = new User(
        FirstName = 'Wanda', LastName = 'Wholesaler', Alias = 'wanda', Username = username,
        Email = UserInfo.getUserEmail(), CommunityNickname = 'wanda' + System.now().getTime(), ContactId = c.Id,
        ProfileId = [SELECT Id FROM Profile WHERE Name = 'Customer Community Plus User' LIMIT 1].Id,
        TimeZoneSidKey = 'Europe/Paris', LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US'
    );
    insert u;
    insert new PermissionSetAssignment(AssigneeId = u.Id,
        PermissionSetId = [SELECT Id FROM PermissionSet WHERE Name = 'CaseIntake_Wholesaler'].Id);
    System.debug('USER ' + username + ' ' + u.Id + ' contact ' + c.Id + ' -> CaseIntake_Wholesaler');
} else {
    System.debug('DONE ' + username + ' ' + users[0].Id);
}
