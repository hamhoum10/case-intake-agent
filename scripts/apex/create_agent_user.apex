// Creates the Einstein agent user that runs the Product Case Intake service agent (Wholesaler site chat)
// and assigns its permission sets. Safe to run again.
String username = 'caseintake.agent.' + UserInfo.getOrganizationId().left(15).toLowerCase() + '@caseintake.demo';
List<User> existing = [SELECT Id FROM User WHERE Username = :username];
User u;
if (existing.isEmpty()) {
    u = new User(
        FirstName = 'Case Intake', LastName = 'Agent', Alias = 'ciagent', Username = username,
        Email = UserInfo.getUserEmail(), CommunityNickname = 'ciagent' + System.now().getTime(),
        ProfileId = [SELECT Id FROM Profile WHERE Name = 'Einstein Agent User' LIMIT 1].Id,
        TimeZoneSidKey = 'Europe/Paris', LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US'
    );
    insert u;
} else {
    u = existing[0];
}
Set<String> wanted = new Set<String>{ 'AgentforceServiceAgentUser', 'CaseIntake_Agent_User', 'EinsteinGPTPromptTemplateUser' };
Set<Id> have = new Set<Id>();
for (PermissionSetAssignment a : [SELECT PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId = :u.Id]) {
    have.add(a.PermissionSetId);
}
List<PermissionSetAssignment> adds = new List<PermissionSetAssignment>();
for (PermissionSet ps : [SELECT Id, Name FROM PermissionSet WHERE Name IN :wanted]) {
    if (!have.contains(ps.Id)) {
        adds.add(new PermissionSetAssignment(AssigneeId = u.Id, PermissionSetId = ps.Id));
    }
    System.debug('PERMSET ' + ps.Name);
}
insert adds;
System.debug('AGENTUSER ' + username + ' ' + u.Id + ' added ' + adds.size());
