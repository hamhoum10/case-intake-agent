// Creates the internal demo users for the Product Case Intake agent and assigns their permission sets.
// Safe to run again: existing users are reused. Emails go to the running admin's address.
String domain = '.' + UserInfo.getOrganizationId().left(15).toLowerCase() + '@caseintake.demo';
Id profileId = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce' LIMIT 1].Id;
Map<String, List<String>> people = new Map<String, List<String>>{
    'boutique' => new List<String>{ 'Bella', 'Boutique', 'CaseIntake_Boutique' },
    'workshop' => new List<String>{ 'Walter', 'Workshop', 'CaseIntake_Internal_Workshop' }
};
for (String key : people.keySet()) {
    List<String> p = people.get(key);
    String username = key + domain;
    List<User> existing = [SELECT Id FROM User WHERE Username = :username];
    User u;
    if (existing.isEmpty()) {
        u = new User(
            FirstName = p[0], LastName = p[1], Alias = key.left(8),
            Username = username, Email = UserInfo.getUserEmail(), CommunityNickname = key + System.now().getTime(),
            ProfileId = profileId, TimeZoneSidKey = 'Europe/Paris', LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US', UserPermissionsSupportUser = false
        );
        insert u;
    } else {
        u = existing[0];
    }
    Id psId = [SELECT Id FROM PermissionSet WHERE Name = :p[2]].Id;
    if ([SELECT COUNT() FROM PermissionSetAssignment WHERE AssigneeId = :u.Id AND PermissionSetId = :psId] == 0) {
        insert new PermissionSetAssignment(AssigneeId = u.Id, PermissionSetId = psId);
    }
    System.debug('USER ' + username + ' ' + u.Id + ' -> ' + p[2]);
}
