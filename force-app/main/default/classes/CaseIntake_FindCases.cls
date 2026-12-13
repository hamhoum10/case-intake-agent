/**
 * Looks up product cases for the person in the chat:
 * every case for View All users (Internal Workshop), the company's cases for site users
 * (Wholesaler), otherwise the cases the person created (Boutique).
 * Runs without sharing because the scope is enforced here from the person's permissions;
 * in a customer chat the running user is the agent user, not the person.
 */
public without sharing class CaseIntake_FindCases {
    public class Request {
        @InvocableVariable(label='Search Text' description='Case number, product, issue or words from the subject. Leave empty for the latest cases.')
        public String searchText;
        @InvocableVariable(label='Status' description='Only cases with this status, for example New, Working or Closed. Leave empty for any status.')
        public String status;
        @InvocableVariable(label='End User Id' description='Messaging end user, contact or user id of the person in a customer chat. Leave empty in the employee agent.')
        public String endUserId;
    }

    public class Response {
        @InvocableVariable(label='Allowed' description='False if the person may not look up cases.')
        public Boolean allowed;
        @InvocableVariable(label='Case Count' description='Number of cases found.')
        public Integer caseCount;
        @InvocableVariable(label='Cases' description='Cases found, newest first: number, subject, status, area, issue, proposed service and date.')
        public String cases;
        @InvocableVariable(label='Scope' description='Which cases were searched: all product cases, the company cases or the person own cases.')
        public String scope;
    }

    @InvocableMethod(label='Find Cases' description='Finds product-support cases the person in the chat may see.')
    public static List<Response> findCases(List<Request> requests) {
        List<Response> out = new List<Response>();
        for (Request req : requests) {
            out.add(find(req));
        }
        return out;
    }

    private static Response find(Request req) {
        Response r = new Response();
        CaseIntake_Access.Person p = CaseIntake_Access.resolve(req.endUserId);
        r.allowed = p.canView;
        r.caseCount = 0;
        r.cases = '';
        if (!p.canView) {
            r.scope = 'none';
            r.cases = 'You do not have access to look up cases.';
            return r;
        }
        String soql = 'SELECT CaseNumber, Subject, Status, Issue_Area__c, Issue_Type__c, Proposed_Service__c, CreatedDate, Account.Name, CreatedBy.Name'
            + ' FROM Case WHERE Intake_Product__c != null';
        Id scopeId;
        if (p.canViewAll) {
            r.scope = 'all product cases';
        } else if (p.isExternal) {
            scopeId = p.accountId;
            soql += ' AND AccountId = :scopeId';
            r.scope = 'cases of ' + p.accountName;
        } else {
            scopeId = p.userId;
            soql += ' AND CreatedById = :scopeId';
            r.scope = 'cases you created';
        }
        String status = String.isBlank(req.status) ? null : req.status.trim();
        if (status != null) {
            soql += ' AND Status = :status';
        }
        String likeText = String.isBlank(req.searchText) ? null : '%' + req.searchText.trim() + '%';
        if (likeText != null) {
            soql += ' AND (CaseNumber LIKE :likeText OR Subject LIKE :likeText OR Issue_Type__c LIKE :likeText OR Issue_Area__c LIKE :likeText OR Intake_Product__r.Name LIKE :likeText)';
        }
        soql += ' ORDER BY CreatedDate DESC LIMIT 20';
        List<Case> rows = Database.queryWithBinds(soql, new Map<String, Object>{
            'scopeId' => scopeId, 'status' => status, 'likeText' => likeText
        }, AccessLevel.SYSTEM_MODE);
        r.caseCount = rows.size();
        List<String> lines = new List<String>();
        for (Case c : rows) {
            String line = c.CaseNumber + ' | ' + c.Subject + ' | ' + c.Status
                + ' | ' + c.Issue_Area__c + ' | ' + c.Issue_Type__c + ' | ' + c.Proposed_Service__c
                + ' | ' + c.CreatedDate.format('yyyy-MM-dd');
            if (p.canViewAll) {
                line += ' | ' + (c.Account?.Name != null ? c.Account.Name : c.CreatedBy.Name);
            }
            lines.add(line);
        }
        r.cases = lines.isEmpty() ? 'No cases found.' : String.join(lines, '\n');
        return r;
    }
}