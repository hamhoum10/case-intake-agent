public with sharing class CaseIntake_AnalyzeProblemPhoto {
    public static final String TEMPLATE = 'CaseIntake_Analyze_Problem';

    public class Request {
        @InvocableVariable(label='Photo Id' description='ContentDocument Id of one problem photo.' required=true)
        public String contentDocumentId;
        @InvocableVariable(label='Product Id' description='Product2 Id returned by Get Product Service Catalog.' required=true)
        public String productId;
    }

    public class Result {
        @InvocableVariable(label='Matched' description='True if the photo matches a known issue in the product catalog.')
        public Boolean matched;
        @InvocableVariable(label='Area' description='Affected area, taken from the catalog.')
        public String area;
        @InvocableVariable(label='Issue' description='Identified issue, taken from the catalog.')
        public String issue;
        @InvocableVariable(label='Recommended Service' description='Service the catalog recommends for this area and issue.')
        public String recommendedService;
        @InvocableVariable(label='Observation' description='Short description of what is visible in the photo.')
        public String observation;
        @InvocableVariable(label='Confidence' description='high, medium or low.')
        public String confidence;
    }

    @InvocableMethod(label='Analyze Problem Photo' description='Identifies the issue and area shown in one problem photo, using only the product catalog, and returns the recommended service.')
    public static List<Result> analyze(List<Request> requests) {
        List<Result> results = new List<Result>();
        for (Request req : requests) {
            Result r = new Result();
            r.matched = false;
            try {
                List<Product_Service_Catalog__c> catalog = [
                    SELECT Area__c, Issue__c, Recommended_Service__c
                    FROM Product_Service_Catalog__c
                    WHERE Product__c = :req.productId
                    WITH USER_MODE
                ];
                Map<String, Object> parsed = CaseIntake_Prompt.parseJson(CaseIntake_Prompt.run(
                    TEMPLATE,
                    CaseIntake_Prompt.documentId(req.contentDocumentId),
                    new Map<String, String>{ 'Catalog' => CaseIntake_GetProductCatalog.catalogText(req.productId) }
                ));
                r.observation = CaseIntake_Prompt.str(parsed, 'observation');
                r.confidence = CaseIntake_Prompt.str(parsed, 'confidence');
                String area = CaseIntake_Prompt.str(parsed, 'area');
                String issue = CaseIntake_Prompt.str(parsed, 'issue');
                // Only accept an area + issue that really exists in the catalog; the service always comes from the catalog.
                for (Product_Service_Catalog__c c : catalog) {
                    if (c.Area__c.equalsIgnoreCase(area) && c.Issue__c.equalsIgnoreCase(issue)) {
                        r.matched = true;
                        r.area = c.Area__c;
                        r.issue = c.Issue__c;
                        r.recommendedService = c.Recommended_Service__c;
                        break;
                    }
                }
                if (!r.matched && String.isBlank(r.observation)) {
                    r.observation = 'The photo could not be analyzed.';
                }
            } catch (Exception e) {
                r.observation = 'The photo could not be analyzed: ' + e.getMessage();
            }
            results.add(r);
        }
        return results;
    }
}