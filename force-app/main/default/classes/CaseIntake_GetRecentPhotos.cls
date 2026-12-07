public with sharing class CaseIntake_GetRecentPhotos {
    private static final Set<String> IMAGE_TYPES = new Set<String>{ 'JPG', 'JPEG', 'PNG', 'GIF', 'WEBP', 'HEIC', 'BMP' };

    public class Request {
        @InvocableVariable(label='Minutes Back' description='How many minutes back to look for uploads. Defaults to 30.')
        public Integer minutesBack;
    }

    public class Result {
        @InvocableVariable(label='Photo Count' description='Number of recent image files found.')
        public Integer photoCount;
        @InvocableVariable(label='Photos' description='Numbered list of recent photos: title, upload time and ContentDocument Id.')
        public String photos;
    }

    @InvocableMethod(label='Get My Recent Photos' description='Lists image files the current user uploaded to Salesforce Files recently, newest first.')
    public static List<Result> getRecentPhotos(List<Request> requests) {
        List<Result> results = new List<Result>();
        for (Request req : requests) {
            Integer minutes = (req.minutesBack == null || req.minutesBack <= 0) ? 30 : req.minutesBack;
            Datetime cutoff = Datetime.now().addMinutes(-minutes);
            List<ContentVersion> versions = [
                SELECT ContentDocumentId, Title, FileType, CreatedDate
                FROM ContentVersion
                WHERE IsLatest = TRUE AND CreatedById = :UserInfo.getUserId()
                    AND CreatedDate >= :cutoff AND FileType IN :IMAGE_TYPES
                WITH USER_MODE
                ORDER BY CreatedDate DESC
                LIMIT 10
            ];
            Result r = new Result();
            r.photoCount = versions.size();
            List<String> lines = new List<String>();
            Integer i = 1;
            for (ContentVersion v : versions) {
                lines.add(i + '. "' + v.Title + '" uploaded ' + v.CreatedDate.format('HH:mm') + ' (id: ' + v.ContentDocumentId + ')');
                i++;
            }
            r.photos = lines.isEmpty() ? 'No photos uploaded in the last ' + minutes + ' minutes.' : String.join(lines, '\n');
            results.add(r);
        }
        return results;
    }
}