public with sharing class CaseIntake_GetProductCatalog {
    public class Request {
        @InvocableVariable(label='Product Name' description='Product name typed by the user or read from the proof of purchase.' required=true)
        public String productName;
    }

    public class Result {
        @InvocableVariable(label='Match Status' description='MATCHED, AMBIGUOUS or NOT_FOUND.')
        public String matchStatus;
        @InvocableVariable(label='Product Id' description='Product2 Id when matched.')
        public String productId;
        @InvocableVariable(label='Product Name' description='Salesforce product name when matched.')
        public String productName;
        @InvocableVariable(label='Candidates' description='Possible products when the match is ambiguous or not found.')
        public String candidates;
        @InvocableVariable(label='Catalog' description='Known issues for the product: Area | Issue | Recommended service.')
        public String catalog;
    }

    @InvocableMethod(label='Get Product Service Catalog' description='Matches a product name to a Salesforce product and returns its known issues, areas and recommended services.')
    public static List<Result> getCatalog(List<Request> requests) {
        List<Product2> products = [SELECT Id, Name, ProductCode FROM Product2 WHERE IsActive = TRUE WITH USER_MODE ORDER BY Name LIMIT 2000];
        List<Result> results = new List<Result>();
        for (Request req : requests) {
            results.add(match(req.productName, products));
        }
        return results;
    }

    private static Result match(String input, List<Product2> products) {
        Result r = new Result();
        String needle = normalize(input);
        List<Product2> best = new List<Product2>();
        Decimal bestScore = 0;
        for (Product2 p : products) {
            Decimal score = score(needle, normalize(p.Name), normalize(p.ProductCode));
            if (score > bestScore) {
                bestScore = score;
                best = new List<Product2>{ p };
            } else if (score == bestScore && score > 0) {
                best.add(p);
            }
        }
        if (best.size() == 1 && bestScore >= 0.5) {
            r.matchStatus = 'MATCHED';
            r.productId = best[0].Id;
            r.productName = best[0].Name;
            r.candidates = '';
            r.catalog = catalogText(best[0].Id);
        } else if (!best.isEmpty() && bestScore > 0) {
            r.matchStatus = 'AMBIGUOUS';
            r.candidates = names(best);
        } else {
            r.matchStatus = 'NOT_FOUND';
            r.candidates = names(products);
        }
        return r;
    }

    /**
     * Share of the product name's words that appear in the input, ignoring spaces
     * (so "10 kW" matches "10kW" and extra receipt words don't hurt). An exact code match scores 1.
     */
    private static Decimal score(String needle, String name, String code) {
        if (String.isBlank(needle) || String.isBlank(name)) {
            return 0;
        }
        String compactNeedle = needle.deleteWhitespace();
        if (String.isNotBlank(code) && compactNeedle.contains(code.deleteWhitespace())) {
            return 1;
        }
        List<String> words = name.split(' ');
        Integer hits = 0;
        for (String w : words) {
            if (compactNeedle.contains(w)) {
                hits++;
            }
        }
        return Decimal.valueOf(hits) / words.size();
    }

    private static String normalize(String s) {
        return s == null ? '' : s.toLowerCase().replaceAll('[^a-z0-9]+', ' ').normalizeSpace();
    }

    private static String names(List<Product2> products) {
        List<String> out = new List<String>();
        for (Product2 p : products) {
            out.add(p.Name);
        }
        return String.join(out, '; ');
    }

    public static String catalogText(Id productId) {
        List<String> lines = new List<String>();
        for (Product_Service_Catalog__c c : [
            SELECT Area__c, Issue__c, Recommended_Service__c, Issue_Description__c
            FROM Product_Service_Catalog__c
            WHERE Product__c = :productId
            WITH USER_MODE
            ORDER BY Area__c, Issue__c
        ]) {
            lines.add(c.Area__c + ' | ' + c.Issue__c + ' | ' + c.Recommended_Service__c
                + (String.isBlank(c.Issue_Description__c) ? '' : ' | Visual cues: ' + c.Issue_Description__c));
        }
        return lines.isEmpty() ? 'No catalog entries for this product.' : String.join(lines, '\n');
    }
}