public with sharing class CaseIntake_ReadReceipt {
    public static final String TEMPLATE = 'CaseIntake_Read_Receipt';

    public class Request {
        @InvocableVariable(label='Photo Id' description='ContentDocument Id of the proof-of-purchase photo.' required=true)
        public String contentDocumentId;
    }

    public class Result {
        @InvocableVariable(label='Readable' description='True if a product name could be read from the photo.')
        public Boolean readable;
        @InvocableVariable(label='Product Name' description='Product name as printed on the proof of purchase.')
        public String productName;
        @InvocableVariable(label='Purchase Date' description='Purchase date if visible, otherwise empty.')
        public String purchaseDate;
        @InvocableVariable(label='Message' description='Explanation when the photo could not be read.')
        public String message;
    }

    @InvocableMethod(label='Read Proof of Purchase' description='Reads the product name and purchase date from a proof-of-purchase photo.')
    public static List<Result> readReceipt(List<Request> requests) {
        List<Result> results = new List<Result>();
        for (Request req : requests) {
            Result r = new Result();
            r.readable = false;
            try {
                Map<String, Object> parsed = CaseIntake_Prompt.parseJson(
                    CaseIntake_Prompt.run(TEMPLATE, CaseIntake_Prompt.documentId(req.contentDocumentId), null)
                );
                r.productName = CaseIntake_Prompt.str(parsed, 'productName');
                r.purchaseDate = CaseIntake_Prompt.str(parsed, 'purchaseDate');
                r.readable = String.isNotBlank(r.productName);
                r.message = r.readable ? '' : 'No product name could be read from this photo.';
            } catch (Exception e) {
                r.message = 'The photo could not be analyzed: ' + e.getMessage();
            }
            results.add(r);
        }
        return results;
    }
}