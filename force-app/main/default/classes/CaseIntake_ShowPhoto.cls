public with sharing class CaseIntake_ShowPhoto {
    private static final Set<String> IMAGE_TYPES = new Set<String>{ 'JPG', 'JPEG', 'PNG', 'GIF', 'WEBP', 'HEIC', 'BMP' };

    public class Request {
        @InvocableVariable(label='Photo Id' description='ContentDocument Id (069...) of the photo to show. Leave empty to show the most recently uploaded photo.')
        public String contentDocumentId;
        @InvocableVariable(label='Photo Title' description='Title (or part of it) of the photo to show, when the user names it instead of giving an id.')
        public String photoTitle;
    }

    public class Response {
        @InvocableVariable(label='Photo' description='The photo, displayed as an image in the chat.')
        public CaseIntake_PhotoPreview photo;
        @InvocableVariable(label='Image Markdown' description='Markdown that displays the photo inline in the chat reply.')
        public String imageMarkdown;
        @InvocableVariable(label='Found' description='True if the photo was found.')
        public Boolean found;
        @InvocableVariable(label='Message' description='Why the photo could not be shown, if it could not.')
        public String message;
    }

    @InvocableMethod(label='Show Photo' description='Displays a photo from Salesforce Files as an image in the chat. Shows the most recent upload when no id is given.')
    public static List<Response> showPhoto(List<Request> requests) {
        List<Response> results = new List<Response>();
        for (Request req : requests) {
            Response res = new Response();
            res.found = false;
            res.message = '';
            List<ContentVersion> versions;
            if (String.isNotBlank(req.contentDocumentId)) {
                String docId = CaseIntake_Prompt.documentId(req.contentDocumentId);
                versions = [
                    SELECT Id, ContentDocumentId, Title, FileType, CreatedDate
                    FROM ContentVersion
                    WHERE ContentDocumentId = :docId AND IsLatest = TRUE
                    WITH USER_MODE
                    LIMIT 1
                ];
            } else if (String.isNotBlank(req.photoTitle)) {
                String pattern = '%' + req.photoTitle.trim() + '%';
                versions = [
                    SELECT Id, ContentDocumentId, Title, FileType, CreatedDate
                    FROM ContentVersion
                    WHERE IsLatest = TRUE AND Title LIKE :pattern AND FileType IN :IMAGE_TYPES
                    WITH USER_MODE
                    ORDER BY CreatedDate DESC
                    LIMIT 1
                ];
            } else {
                versions = [
                    SELECT Id, ContentDocumentId, Title, FileType, CreatedDate
                    FROM ContentVersion
                    WHERE IsLatest = TRUE AND CreatedById = :UserInfo.getUserId() AND FileType IN :IMAGE_TYPES
                    WITH USER_MODE
                    ORDER BY CreatedDate DESC
                    LIMIT 1
                ];
            }
            if (versions.isEmpty()) {
                res.message = String.isNotBlank(req.contentDocumentId) ? 'No photo found with that id.'
                    : String.isNotBlank(req.photoTitle) ? 'No photo found with a title like "' + req.photoTitle + '".'
                    : 'You have not uploaded any photo yet.';
            } else if (!IMAGE_TYPES.contains(versions[0].FileType)) {
                res.message = '"' + versions[0].Title + '" is a ' + versions[0].FileType + ' file, not an image.';
            } else {
                ContentVersion v = versions[0];
                CaseIntake_PhotoPreview p = new CaseIntake_PhotoPreview();
                p.title = v.Title;
                p.contentDocumentId = v.ContentDocumentId;
                p.contentVersionId = v.Id;
                p.fileType = v.FileType;
                p.uploadedAt = v.CreatedDate.format('yyyy-MM-dd HH:mm');
                p.imageUrl = '/sfc/servlet.shepherd/version/download/' + v.Id;
                res.photo = p;
                // Image wrapped in a link: clicking it opens the file at full size in the Salesforce file viewer.
                String alt = v.Title.replace('[', '(').replace(']', ')');
                res.imageMarkdown = '[![' + alt + '](' + p.imageUrl + ')](' + fullSizeUrl(v.ContentDocumentId) + ')';
                res.found = true;
            }
            results.add(res);
        }
        return results;
    }

    /** Lightning file preview page: shows the photo full size, with zoom and download. */
    public static String fullSizeUrl(Id contentDocumentId) {
        return '/lightning/r/ContentDocument/' + contentDocumentId + '/view';
    }
}