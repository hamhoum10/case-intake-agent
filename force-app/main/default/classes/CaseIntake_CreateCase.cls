public with sharing class CaseIntake_CreateCase {
    public class Request {
        @InvocableVariable(label='Product Id' description='Product2 Id of the confirmed product.' required=true)
        public String productId;
        @InvocableVariable(label='Area' description='Confirmed area, from the product catalog.' required=true)
        public String area;
        @InvocableVariable(label='Issue' description='Confirmed issue, from the product catalog.' required=true)
        public String issue;
        @InvocableVariable(label='Proposed Service' description='Confirmed service, from the product catalog.' required=true)
        public String proposedService;
        @InvocableVariable(label='Description' description='Summary of the problem and what the photos show.')
        public String description;
        @InvocableVariable(label='Photo Ids' description='Comma-separated ContentDocument Ids of all photos to attach.')
        public String photoIds;
        @InvocableVariable(label='Purchase Product Name' description='Product name as read from the proof of purchase, if any.')
        public String purchaseProductName;
        @InvocableVariable(label='End User Id' description='Messaging end user, contact or user id of the person in a customer chat. Leave empty in the employee agent.')
        public String endUserId;
    }

    public class Result {
        @InvocableVariable(label='Success' description='True if the case was created.')
        public Boolean success;
        @InvocableVariable(label='Case Id' description='Id of the new case.')
        public String caseId;
        @InvocableVariable(label='Case Number' description='Number of the new case.')
        public String caseNumber;
        @InvocableVariable(label='Message' description='Error details when the case was not created.')
        public String message;
    }

    @InvocableMethod(label='Create Product Case' description='Creates a confirmed product-support case and attaches the photos.')
    public static List<Result> createCase(List<Request> requests) {
        List<Result> results = new List<Result>();
        for (Request req : requests) {
            results.add(create(req));
        }
        return results;
    }

    private static Result create(Request req) {
        Result r = new Result();
        r.success = false;
        CaseIntake_Access.Person person = CaseIntake_Access.resolve(req.endUserId);
        if (!person.canCreate) {
            r.message = 'You do not have permission to create cases. You can only look up cases.';
            return r;
        }
        List<Product_Service_Catalog__c> entries = [
            SELECT Id, Product__r.Name
            FROM Product_Service_Catalog__c
            WHERE Product__c = :req.productId AND Area__c = :req.area
                AND Issue__c = :req.issue AND Recommended_Service__c = :req.proposedService
            WITH USER_MODE
            LIMIT 1
        ];
        if (entries.isEmpty()) {
            r.message = 'This area, issue and service combination is not in the catalog for this product.';
            return r;
        }
        Savepoint sp = Database.setSavepoint();
        try {
            Case c = new Case(
                Subject = (entries[0].Product__r.Name + ' - ' + req.issue).left(255),
                Description = req.description,
                Intake_Product__c = req.productId,
                Issue_Area__c = req.area,
                Issue_Type__c = req.issue,
                Proposed_Service__c = req.proposedService,
                Purchase_Product_Name__c = String.isBlank(req.purchaseProductName) ? null : req.purchaseProductName.left(255),
                Origin = person.isExternal ? 'Web' : null
            );
            if (person.isExternal) {
                // Customer chat: the case belongs to the site user's contact and company.
                c.ContactId = person.contactId;
                c.AccountId = person.accountId;
            }
            insert as user c;
            List<ContentDocumentLink> links = new List<ContentDocumentLink>();
            for (String docId : splitIds(req.photoIds)) {
                links.add(new ContentDocumentLink(ContentDocumentId = docId, LinkedEntityId = c.Id, ShareType = 'V'));
            }
            if (!links.isEmpty()) {
                insert links;
            }
            r.success = true;
            r.message = '';
            r.caseId = c.Id;
            r.caseNumber = [SELECT CaseNumber FROM Case WHERE Id = :c.Id].CaseNumber;
        } catch (Exception e) {
            Database.rollback(sp);
            r.message = 'The case could not be created: ' + e.getMessage();
        }
        return r;
    }

    private static Set<String> splitIds(String ids) {
        Set<String> out = new Set<String>();
        if (String.isBlank(ids)) {
            return out;
        }
        for (String part : ids.split('[,;\\s]+')) {
            String docId = CaseIntake_Prompt.documentId(part);
            if (docId != null) {
                out.add(docId);
            }
        }
        return out;
    }
}