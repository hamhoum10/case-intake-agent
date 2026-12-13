/**
 * Who is using the agent, and what may they do with cases.
 *
 * Employee agent: the running user is the person in the chat.
 * Service agent (Experience Cloud chat): the running user is the Einstein agent user, so the
 * person is resolved from the verified messaging end user, contact or user id passed by the agent.
 *
 * Rights come from custom permissions granted by the permission sets:
 *   CaseIntake_Create_Cases    - may create cases with the agent (Boutique, Wholesaler)
 *   CaseIntake_View_Cases      - may look up their own cases (all three)
 *   CaseIntake_View_All_Cases  - may look up every product case (Internal Workshop)
 */
public without sharing class CaseIntake_Access {
    public static final String CREATE_CASES = 'CaseIntake_Create_Cases';
    public static final String VIEW_CASES = 'CaseIntake_View_Cases';
    public static final String VIEW_ALL_CASES = 'CaseIntake_View_All_Cases';

    public class Person {
        public Id userId;
        public String name;
        public Id contactId;
        public Id accountId;
        public String accountName;
        public Boolean isExternal;
        public Boolean canCreate;
        public Boolean canView;
        public Boolean canViewAll;
    }

    /** Resolves the person from an optional end-user id (0PA MessagingEndUser, 003 Contact or 005 User). */
    public static Person resolve(String endUserId) {
        Id userId = UserInfo.getUserId();
        Boolean fromChannel = false;
        // Only the Einstein agent user (customer chats) may act for someone else. For everyone
        // else the id is ignored, so an employee cannot borrow another person's rights.
        String key = String.isBlank(endUserId) || !runningAsAgentUser() ? '' : endUserId.trim();
        if (key.startsWith('0PA')) {
            List<MessagingEndUser> endUsers = [SELECT ContactId FROM MessagingEndUser WHERE Id = :key LIMIT 1];
            key = endUsers.isEmpty() || endUsers[0].ContactId == null ? '' : String.valueOf(endUsers[0].ContactId);
            fromChannel = true;
        }
        if (key.startsWith('003')) {
            List<User> users = [SELECT Id FROM User WHERE ContactId = :key AND IsActive = TRUE LIMIT 1];
            userId = users.isEmpty() ? null : users[0].Id;
            fromChannel = true;
        } else if (key.startsWith('005')) {
            userId = key;
            fromChannel = true;
        } else if (fromChannel) {
            userId = null;
        }
        Person p = new Person();
        p.canCreate = false;
        p.canView = false;
        p.canViewAll = false;
        p.isExternal = false;
        if (userId == null) {
            return p;
        }
        User u = [SELECT Id, Name, ContactId, AccountId, Account.Name FROM User WHERE Id = :userId];
        p.userId = u.Id;
        p.name = u.Name;
        p.contactId = u.ContactId;
        p.accountId = u.AccountId;
        p.accountName = u.AccountId == null ? null : u.Account.Name;
        p.isExternal = u.ContactId != null;
        Set<String> granted = grantedPermissions(u.Id, fromChannel);
        p.canCreate = granted.contains(CREATE_CASES);
        p.canViewAll = granted.contains(VIEW_ALL_CASES);
        p.canView = p.canViewAll || granted.contains(VIEW_CASES);
        return p;
    }

    @TestVisible
    private static Boolean agentUserOverride;

    private static Boolean runningAsAgentUser() {
        if (agentUserOverride != null) {
            return agentUserOverride;
        }
        String licenseKey = [
            SELECT Profile.UserLicense.LicenseDefinitionKey FROM User WHERE Id = :UserInfo.getUserId()
        ].Profile.UserLicense.LicenseDefinitionKey;
        return licenseKey == 'PID_DigitalAgent' || licenseKey == 'PID_DigitalAgentExternal';
    }

    private static Set<String> grantedPermissions(Id userId, Boolean fromChannel) {
        Set<String> names = new Set<String>{ CREATE_CASES, VIEW_CASES, VIEW_ALL_CASES };
        Set<String> granted = new Set<String>();
        if (!fromChannel && userId == UserInfo.getUserId()) {
            for (String n : names) {
                if (FeatureManagement.checkPermission(n)) {
                    granted.add(n);
                }
            }
            return granted;
        }
        Map<Id, String> permById = new Map<Id, String>();
        for (CustomPermission cp : [SELECT Id, DeveloperName FROM CustomPermission WHERE DeveloperName IN :names]) {
            permById.put(cp.Id, cp.DeveloperName);
        }
        for (SetupEntityAccess sea : [
            SELECT SetupEntityId FROM SetupEntityAccess
            WHERE SetupEntityId IN :permById.keySet()
                AND ParentId IN (SELECT PermissionSetId FROM PermissionSetAssignment WHERE AssigneeId = :userId)
        ]) {
            granted.add(permById.get(sea.SetupEntityId));
        }
        return granted;
    }
}
