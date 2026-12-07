// Creates one example past case through the agent's real actions (template: placeholders are filled in by make-past-cases.sh).
String receiptId = '__RECEIPT__';
String productName = '__PRODUCT__';
String photoId = '__PHOTO__';
if (String.isNotBlank(receiptId)) {
    CaseIntake_ReadReceipt.Request rr = new CaseIntake_ReadReceipt.Request();
    rr.contentDocumentId = receiptId;
    CaseIntake_ReadReceipt.Result receipt = CaseIntake_ReadReceipt.readReceipt(new List<CaseIntake_ReadReceipt.Request>{ rr })[0];
    System.debug('RECEIPT ' + JSON.serialize(receipt));
    if (receipt.readable) productName = receipt.productName;
}
CaseIntake_GetProductCatalog.Request cr = new CaseIntake_GetProductCatalog.Request();
cr.productName = productName;
CaseIntake_GetProductCatalog.Result product = CaseIntake_GetProductCatalog.getCatalog(new List<CaseIntake_GetProductCatalog.Request>{ cr })[0];
System.debug('PRODUCT ' + product.matchStatus + ' ' + product.productName);

CaseIntake_AnalyzeProblemPhoto.Request ar = new CaseIntake_AnalyzeProblemPhoto.Request();
ar.contentDocumentId = photoId;
ar.productId = product.productId;
CaseIntake_AnalyzeProblemPhoto.Result analysis = CaseIntake_AnalyzeProblemPhoto.analyze(new List<CaseIntake_AnalyzeProblemPhoto.Request>{ ar })[0];
System.debug('ANALYSIS ' + JSON.serialize(analysis));
if (!analysis.matched) return;

CaseIntake_CreateCase.Request req = new CaseIntake_CreateCase.Request();
req.productId = product.productId;
req.area = analysis.area;
req.issue = analysis.issue;
req.proposedService = analysis.recommendedService;
req.description = analysis.observation;
req.photoIds = String.isBlank(receiptId) ? photoId : receiptId + ',' + photoId;
req.purchaseProductName = String.isBlank(receiptId) ? null : productName;
CaseIntake_CreateCase.Result created = CaseIntake_CreateCase.createCase(new List<CaseIntake_CreateCase.Request>{ req })[0];
System.debug('CASE ' + JSON.serialize(created));
if (created.success) {
    Account acc = [SELECT Id, (SELECT Id FROM Contacts LIMIT 1) FROM Account WHERE Name = '__ACCOUNT__' LIMIT 1];
    update new Case(Id = created.caseId, AccountId = acc.Id, ContactId = acc.Contacts.isEmpty() ? null : acc.Contacts[0].Id,
        Status = '__STATUS__', Priority = '__PRIORITY__', Origin = '__ORIGIN__');
}
