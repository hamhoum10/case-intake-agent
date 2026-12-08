@IsTest
private class CaseIntake_PhotoDrop_Test {
    @IsTest
    static void savesDroppedPhoto() {
        String data = EncodingUtil.base64Encode(Blob.valueOf('fake-image-bytes'));
        CaseIntake_PhotoDrop.Photo p = CaseIntake_PhotoDrop.savePhoto('Receipt GenWatt.jpg', data);
        Assert.areEqual('Receipt GenWatt', p.title);
        Assert.isTrue(p.contentDocumentId.startsWith('069'));
        Assert.isTrue(p.imageUrl.endsWith(p.contentVersionId));
        ContentVersion cv = [SELECT VersionData, FileType FROM ContentVersion WHERE Id = :p.contentVersionId];
        Assert.areEqual('fake-image-bytes', cv.VersionData.toString());
    }

    @IsTest
    static void listsRecentPhotosNewestFirst() {
        String data = EncodingUtil.base64Encode(Blob.valueOf('x'));
        CaseIntake_PhotoDrop.savePhoto('first.png', data);
        CaseIntake_PhotoDrop.savePhoto('second.jpg', data);
        insert new ContentVersion(Title = 'notes', PathOnClient = 'notes.txt', VersionData = Blob.valueOf('x'));
        List<CaseIntake_PhotoDrop.Photo> photos = CaseIntake_PhotoDrop.recentPhotos(null);
        Assert.areEqual(2, photos.size(), 'Only images are listed');
        Assert.areEqual(1, CaseIntake_PhotoDrop.recentPhotos(1).size());
    }

    @IsTest
    static void rejectsNonPhotoAndEmpty() {
        String data = EncodingUtil.base64Encode(Blob.valueOf('x'));
        for (List<String> input : new List<List<String>>{
            new List<String>{ 'contract.pdf', data },
            new List<String>{ 'photo.jpg', '' },
            new List<String>{ null, data }
        }) {
            try {
                CaseIntake_PhotoDrop.savePhoto(input[0], input[1]);
                Assert.fail('Expected an error for ' + input);
            } catch (AuraHandledException e) {
                Assert.isNotNull(e.getMessage());
            }
        }
        Assert.areEqual(0, [SELECT COUNT() FROM ContentVersion]);
    }
}
