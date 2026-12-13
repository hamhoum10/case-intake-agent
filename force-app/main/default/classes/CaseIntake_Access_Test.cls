@IsTest
private class CaseIntake_Access_Test {
    private static User makeUser(String alias, String permSet) {
        Profile prof = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            Alias = alias, LastName = alias, Email = alias + '@example.com',
            Username = alias + '.' + System.currentTimeMillis() + '@caseintake.test',
            ProfileId = prof.Id, TimeZoneSidKey = 'Europe/Paris', LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US'
        );
        insert u;
        Id psId = [SELECT Id FROM PermissionSet WHERE Name = :permSet].Id;
        insert new PermissionSetAssignment(AssigneeId = u.Id, PermissionSetId = psId);
        return u;
    }

    private static Id seedCase(User owner) {
        Product2 prod = new Product2(Name = 'GenWatt Test 1kW', IsActive = true);
        Case c;
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert prod;
        }
        System.runAs(owner) {
            c = new Case(Subject = 'GenWatt Test 1kW - Leak', Intake_Product__c = prod.Id, Issue_Area__c = 'Engine',
                Issue_Type__c = 'Leak', Proposed_Service__c = 'Repair');
            insert c;
        }
        return c.Id;
    }

    private static CaseIntake_FindCases.Response find(String endUserId) {
        CaseIntake_FindCases.Request req = new CaseIntake_FindCases.Request();
        req.endUserId = endUserId;
        return CaseIntake_FindCases.findCases(new List<CaseIntake_FindCases.Request>{ req })[0];
    }

    private static CaseIntake_GetAccess.Response access(String endUserId) {
        CaseIntake_GetAccess.Request req = new CaseIntake_GetAccess.Request();
        req.endUserId = endUserId;
        return CaseIntake_GetAccess.getAccess(new List<CaseIntake_GetAccess.Request>{ req })[0];
    }

    @IsTest
    static void boutiqueCreatesAndSeesOwnCases() {
        User boutique = makeUser('btq', 'CaseIntake_Boutique');
        User other = makeUser('btq2', 'CaseIntake_Boutique');
        seedCase(boutique);
        seedCase(other);
        System.runAs(boutique) {
            CaseIntake_GetAccess.Response a = access(null);
            Assert.isTrue(a.canCreate);
            Assert.isTrue(a.canView);
            Assert.isFalse(a.canViewAll);
            CaseIntake_FindCases.Response r = find(null);
            Assert.isTrue(r.allowed);
            Assert.areEqual(1, r.caseCount, 'Only the cases this boutique user created');
            Assert.areEqual('cases you created', r.scope);
        }
    }

    @IsTest
    static void workshopSeesAllCasesButCannotCreate() {
        User workshop = makeUser('wks', 'CaseIntake_Internal_Workshop');
        seedCase(makeUser('btq', 'CaseIntake_Boutique'));
        seedCase(makeUser('btq2', 'CaseIntake_Boutique'));
        System.runAs(workshop) {
            CaseIntake_GetAccess.Response a = access(null);
            Assert.isFalse(a.canCreate);
            Assert.isTrue(a.canViewAll);
            CaseIntake_FindCases.Response r = find(null);
            Assert.areEqual(2, r.caseCount);
            Assert.areEqual('all product cases', r.scope);

            CaseIntake_CreateCase.Request req = new CaseIntake_CreateCase.Request();
            req.productId = [SELECT Id FROM Product2 LIMIT 1].Id;
            req.area = 'Engine';
            req.issue = 'Leak';
            req.proposedService = 'Repair';
            CaseIntake_CreateCase.Result res = CaseIntake_CreateCase.createCase(new List<CaseIntake_CreateCase.Request>{ req })[0];
            Assert.isFalse(res.success);
            Assert.isTrue(res.message.contains('permission'));
        }
    }

    @IsTest
    static void employeeCannotBorrowAnotherPersonsRights() {
        User workshop = makeUser('wks', 'CaseIntake_Internal_Workshop');
        User boutique = makeUser('btq', 'CaseIntake_Boutique');
        System.runAs(workshop) {
            // Not the agent user: the id is ignored and the workshop user's own rights apply.
            Assert.isFalse(access(boutique.Id).canCreate);
        }
    }

    @IsTest
    static void agentUserActsForVerifiedPerson() {
        User boutique = makeUser('btq', 'CaseIntake_Boutique');
        User nobody = makeUser('nob', 'Product_Case_Intake_Access');
        seedCase(boutique);
        CaseIntake_Access.agentUserOverride = true;
        System.runAs(nobody) {
            CaseIntake_GetAccess.Response a = access(boutique.Id);
            Assert.isTrue(a.canCreate);
            Assert.isFalse(a.canViewAll);
            Assert.areEqual(1, find(boutique.Id).caseCount);
            Assert.isFalse(access('003000000000000AAA').canView, 'Unknown contact has no rights');
        }
    }

    @IsTest
    static void noPermissionSetMeansNoAccess() {
        Profile prof = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(Alias = 'none', LastName = 'none', Email = 'none@example.com',
            Username = 'none.' + System.currentTimeMillis() + '@caseintake.test', ProfileId = prof.Id,
            TimeZoneSidKey = 'Europe/Paris', LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US');
        insert u;
        System.runAs(u) {
            CaseIntake_FindCases.Response r = find(null);
            Assert.isFalse(r.allowed);
            Assert.areEqual(0, r.caseCount);
        }
    }
}
