public with sharing class CaseIntake_GetAccess {
    public class Request {
        @InvocableVariable(label='End User Id' description='Messaging end user, contact or user id of the person in a customer chat. Leave empty in the employee agent.')
        public String endUserId;
    }

    public class Response {
        @InvocableVariable(label='Can Create Cases' description='True if the person may create cases with the agent.')
        public Boolean canCreate;
        @InvocableVariable(label='Can View Cases' description='True if the person may look up cases.')
        public Boolean canView;
        @InvocableVariable(label='Can View All Cases' description='True if the person may look up every product case, not only their own.')
        public Boolean canViewAll;
        @InvocableVariable(label='Person' description='Name of the person, and their company for site users.')
        public String person;
    }

    @InvocableMethod(label='Get My Case Access' description='Tells what the person in the chat may do: create cases, view their own cases, or view all cases.')
    public static List<Response> getAccess(List<Request> requests) {
        List<Response> out = new List<Response>();
        for (Request req : requests) {
            CaseIntake_Access.Person p = CaseIntake_Access.resolve(req == null ? null : req.endUserId);
            Response r = new Response();
            r.canCreate = p.canCreate;
            r.canView = p.canView;
            r.canViewAll = p.canViewAll;
            r.person = p.userId == null ? 'unknown user'
                : p.accountName == null ? p.name : p.name + ' (' + p.accountName + ')';
            out.add(r);
        }
        return out;
    }
}