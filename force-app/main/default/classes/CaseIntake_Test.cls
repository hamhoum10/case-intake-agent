@IsTest
private class CaseIntake_Test {
    @TestSetup
    static void setup() {
        Product2 p = new Product2(Name = 'GenWatt Diesel 10kW', ProductCode = 'GC1020', IsActive = true);
        Product2 other = new Product2(Name = 'GenWatt Propane 100kW', ProductCode = 'GC3020', IsActive = true);
        insert new List<Product2>{ p, other };
        insert new Product_Service_Catalog__c(
            Product__c = p.Id, Area__c = 'Fuel System', Issue__c = 'Fuel leak',
            Recommended_Service__c = 'Fuel line and seal replacement', Issue_Description__c = 'Wet patches'
        );
        insert new ContentVersion(Title = 'leak', PathOnClient = 'leak.jpg', VersionData = Blob.valueOf('img'));
    }

    static Product2 diesel() {
        return [SELECT Id FROM Product2 WHERE ProductCode = 'GC1020'];
    }

    static String photoId() {
        return [SELECT ContentDocumentId FROM ContentVersion LIMIT 1].ContentDocumentId;
    }

    @IsTest
    static void recentPhotosListsUploads() {
        CaseIntake_GetRecentPhotos.Request req = new CaseIntake_GetRecentPhotos.Request();
        CaseIntake_GetRecentPhotos.Result r = CaseIntake_GetRecentPhotos.getRecentPhotos(new List<CaseIntake_GetRecentPhotos.Request>{ req })[0];
        Assert.areEqual(1, r.photoCount);
        Assert.isTrue(r.photos.contains(photoId()));
    }

    @IsTest
    static void readReceiptParsesJson() {
        CaseIntake_Prompt.mockResponse = 'Here you go: {"productName": "GenWatt Diesel 10kW", "purchaseDate": "2026-03-01"}';
        CaseIntake_ReadReceipt.Request req = new CaseIntake_ReadReceipt.Request();
        req.contentDocumentId = photoId();
        CaseIntake_ReadReceipt.Result r = CaseIntake_ReadReceipt.readReceipt(new List<CaseIntake_ReadReceipt.Request>{ req })[0];
        Assert.isTrue(r.readable);
        Assert.areEqual('GenWatt Diesel 10kW', r.productName);
    }

    @IsTest
    static void readReceiptHandlesUnreadable() {
        CaseIntake_Prompt.mockResponse = 'no json';
        CaseIntake_ReadReceipt.Request req = new CaseIntake_ReadReceipt.Request();
        req.contentDocumentId = photoId();
        Assert.isFalse(CaseIntake_ReadReceipt.readReceipt(new List<CaseIntake_ReadReceipt.Request>{ req })[0].readable);
    }

    @IsTest
    static void catalogMatchesProduct() {
        CaseIntake_GetProductCatalog.Request req = new CaseIntake_GetProductCatalog.Request();
        req.productName = 'genwatt diesel 10 kW generator';
        CaseIntake_GetProductCatalog.Result r = CaseIntake_GetProductCatalog.getCatalog(new List<CaseIntake_GetProductCatalog.Request>{ req })[0];
        Assert.areEqual('MATCHED', r.matchStatus, r.candidates);
        Assert.isTrue(r.catalog.contains('Fuel leak'));
    }

    @IsTest
    static void catalogReportsAmbiguousAndNotFound() {
        CaseIntake_GetProductCatalog.Request amb = new CaseIntake_GetProductCatalog.Request();
        amb.productName = 'GenWatt';
        CaseIntake_GetProductCatalog.Request none = new CaseIntake_GetProductCatalog.Request();
        none.productName = 'toaster';
        List<CaseIntake_GetProductCatalog.Result> rs = CaseIntake_GetProductCatalog.getCatalog(new List<CaseIntake_GetProductCatalog.Request>{ amb, none });
        Assert.areEqual('AMBIGUOUS', rs[0].matchStatus);
        Assert.areEqual('NOT_FOUND', rs[1].matchStatus);
    }

    @IsTest
    static void analyzeAcceptsOnlyCatalogIssues() {
        CaseIntake_AnalyzeProblemPhoto.Request req = new CaseIntake_AnalyzeProblemPhoto.Request();
        req.contentDocumentId = photoId();
        req.productId = diesel().Id;
        CaseIntake_Prompt.mockResponse = '{"area": "fuel system", "issue": "fuel leak", "observation": "Fuel dripping", "confidence": "high"}';
        CaseIntake_AnalyzeProblemPhoto.Result ok = CaseIntake_AnalyzeProblemPhoto.analyze(new List<CaseIntake_AnalyzeProblemPhoto.Request>{ req })[0];
        Assert.isTrue(ok.matched);
        Assert.areEqual('Fuel line and seal replacement', ok.recommendedService);

        CaseIntake_Prompt.mockResponse = '{"area": "Wheels", "issue": "Flat tire", "observation": "A flat tire", "confidence": "low"}';
        CaseIntake_AnalyzeProblemPhoto.Result miss = CaseIntake_AnalyzeProblemPhoto.analyze(new List<CaseIntake_AnalyzeProblemPhoto.Request>{ req })[0];
        Assert.isFalse(miss.matched);
        Assert.areEqual('A flat tire', miss.observation);
    }

    // A user who may create cases with the agent (Boutique permission set).
    static User boutiqueUser() {
        Profile prof = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(Alias = 'btq', LastName = 'Boutique', Email = 'btq@example.com',
            Username = 'btq.' + System.currentTimeMillis() + '@caseintake.test', ProfileId = prof.Id,
            TimeZoneSidKey = 'Europe/Paris', LocaleSidKey = 'en_US', EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'en_US');
        insert u;
        insert new PermissionSetAssignment(AssigneeId = u.Id,
            PermissionSetId = [SELECT Id FROM PermissionSet WHERE Name = 'CaseIntake_Boutique'].Id);
        return u;
    }

    @IsTest
    static void createCaseAttachesPhotos() {
        Id productId = diesel().Id;
        System.runAs(boutiqueUser()) {
            ContentVersion cv = new ContentVersion(Title = 'my leak', PathOnClient = 'my-leak.jpg', VersionData = Blob.valueOf('img'));
            insert cv;
            CaseIntake_CreateCase.Request req = new CaseIntake_CreateCase.Request();
            req.productId = productId;
            req.area = 'Fuel System';
            req.issue = 'Fuel leak';
            req.proposedService = 'Fuel line and seal replacement';
            req.description = 'Leak under the tank';
            req.photoIds = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
            CaseIntake_CreateCase.Result r = CaseIntake_CreateCase.createCase(new List<CaseIntake_CreateCase.Request>{ req })[0];
            Assert.isTrue(r.success, r.message);
            Assert.isNotNull(r.caseNumber);
            Assert.areEqual(1, [SELECT COUNT() FROM ContentDocumentLink WHERE LinkedEntityId = :r.caseId]);
        }
    }

    @IsTest
    static void createCaseRejectsNonCatalogCombination() {
        CaseIntake_CreateCase.Request req = new CaseIntake_CreateCase.Request();
        req.productId = diesel().Id;
        req.area = 'Fuel System';
        req.issue = 'Fuel leak';
        req.proposedService = 'Made-up service';
        CaseIntake_CreateCase.Result r = CaseIntake_CreateCase.createCase(new List<CaseIntake_CreateCase.Request>{ req })[0];
        Assert.isFalse(r.success);
        Assert.areEqual(0, [SELECT COUNT() FROM Case]);
    }
}
