@IsTest
private class CaseIntake_ShowPhoto_Test {
    private static Id upload(String title, String ext) {
        ContentVersion cv = new ContentVersion(Title = title, PathOnClient = title + '.' + ext, VersionData = Blob.valueOf('x'));
        insert cv;
        return [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
    }

    private static CaseIntake_ShowPhoto.Response run(String docId) {
        CaseIntake_ShowPhoto.Request req = new CaseIntake_ShowPhoto.Request();
        req.contentDocumentId = docId;
        return CaseIntake_ShowPhoto.showPhoto(new List<CaseIntake_ShowPhoto.Request>{ req })[0];
    }

    @IsTest
    static void showsLatestPhotoWhenNoId() {
        Id docId = upload('Leak photo', 'jpg');
        CaseIntake_ShowPhoto.Response r = run(null);
        Assert.isTrue(r.found);
        Assert.areEqual(docId, r.photo.contentDocumentId);
        Assert.areEqual('Leak photo', r.photo.title);
        Assert.isTrue(r.photo.imageUrl.contains(r.photo.contentVersionId));
        Assert.areEqual('[![Leak photo](' + r.photo.imageUrl + ')](/lightning/r/ContentDocument/' + docId + '/view)', r.imageMarkdown);
    }

    @IsTest
    static void showsPhotoById() {
        Id docId = upload('Receipt', 'png');
        CaseIntake_ShowPhoto.Response r = run(docId);
        Assert.isTrue(r.found);
        Assert.areEqual('Receipt', r.photo.title);
    }

    @IsTest
    static void showsPhotoByTitle() {
        upload('Radiator leak', 'jpg');
        upload('Receipt', 'png');
        CaseIntake_ShowPhoto.Request req = new CaseIntake_ShowPhoto.Request();
        req.photoTitle = 'radiator';
        CaseIntake_ShowPhoto.Response r = CaseIntake_ShowPhoto.showPhoto(new List<CaseIntake_ShowPhoto.Request>{ req })[0];
        Assert.isTrue(r.found);
        Assert.areEqual('Radiator leak', r.photo.title);
        req.photoTitle = 'nothing like this';
        Assert.isFalse(CaseIntake_ShowPhoto.showPhoto(new List<CaseIntake_ShowPhoto.Request>{ req })[0].found);
    }

    @IsTest
    static void acceptsChatUploadVersionId() {
        Id docId = upload('Dropped in chat', 'jpg');
        Id versionId = [SELECT Id FROM ContentVersion WHERE ContentDocumentId = :docId AND IsLatest = TRUE].Id;
        Assert.areEqual(docId, CaseIntake_Prompt.documentId(versionId));
        Assert.areEqual(docId, CaseIntake_Prompt.documentId(docId));
        Assert.isNull(CaseIntake_Prompt.documentId('not-an-id'));
        Assert.isNull(CaseIntake_Prompt.documentId(null));
        CaseIntake_ShowPhoto.Response r = run(versionId);
        Assert.isTrue(r.found);
        Assert.areEqual('Dropped in chat', r.photo.title);
    }

    @IsTest
    static void rejectsNonImageAndMissing() {
        Id docId = upload('Notes', 'txt');
        Assert.isFalse(run(docId).found);
        Assert.isFalse(run('069000000000000AAA').found);
        Assert.isFalse(run(null).found);
    }
}
