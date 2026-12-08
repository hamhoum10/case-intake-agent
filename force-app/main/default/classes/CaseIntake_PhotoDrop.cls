/**
 * Backs the Photo Drop utility-bar component: saves a photo dragged onto the page
 * to Salesforce Files, and lists the user's latest photos, so the agent can read them
 * without the user going to the Files tab first.
 */
public with sharing class CaseIntake_PhotoDrop {
    private static final Set<String> IMAGE_TYPES = new Set<String>{ 'JPG', 'JPEG', 'PNG', 'GIF', 'WEBP', 'HEIC', 'BMP' };

    public class Photo {
        @AuraEnabled public String contentDocumentId;
        @AuraEnabled public String contentVersionId;
        @AuraEnabled public String title;
        @AuraEnabled public String imageUrl;
        @AuraEnabled public String uploadedAt;
    }

    @AuraEnabled
    public static Photo savePhoto(String fileName, String base64Data) {
        if (String.isBlank(fileName) || String.isBlank(base64Data)) {
            throw new AuraHandledException('No photo was received.');
        }
        String name = fileName.trim();
        String ext = name.contains('.') ? name.substringAfterLast('.').toUpperCase() : '';
        if (!IMAGE_TYPES.contains(ext)) {
            throw new AuraHandledException('"' + name + '" is not a photo. Drop a JPG, PNG, GIF, WEBP or HEIC file.');
        }
        String title = name.substringBeforeLast('.');
        ContentVersion cv = new ContentVersion(
            Title = title,
            PathOnClient = name,
            VersionData = EncodingUtil.base64Decode(base64Data)
        );
        Database.insert(cv, AccessLevel.USER_MODE);
        ContentVersion saved = [
            SELECT Id, ContentDocumentId, Title, CreatedDate
            FROM ContentVersion WHERE Id = :cv.Id WITH USER_MODE LIMIT 1
        ];
        return toPhoto(saved);
    }

    @AuraEnabled
    public static List<Photo> recentPhotos(Integer maxCount) {
        Integer n = (maxCount == null || maxCount < 1 || maxCount > 20) ? 5 : maxCount;
        List<Photo> photos = new List<Photo>();
        for (ContentVersion v : [
            SELECT Id, ContentDocumentId, Title, CreatedDate
            FROM ContentVersion
            WHERE IsLatest = TRUE AND CreatedById = :UserInfo.getUserId() AND FileType IN :IMAGE_TYPES
            WITH USER_MODE
            ORDER BY CreatedDate DESC
            LIMIT :n
        ]) {
            photos.add(toPhoto(v));
        }
        return photos;
    }

    private static Photo toPhoto(ContentVersion v) {
        Photo p = new Photo();
        p.contentDocumentId = v.ContentDocumentId;
        p.contentVersionId = v.Id;
        p.title = v.Title;
        p.imageUrl = '/sfc/servlet.shepherd/version/download/' + v.Id;
        p.uploadedAt = v.CreatedDate.format('yyyy-MM-dd HH:mm');
        return p;
    }
}
