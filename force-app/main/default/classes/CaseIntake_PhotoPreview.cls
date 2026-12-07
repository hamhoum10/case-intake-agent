/** Data shown by the photo preview card in the Agentforce chat (Lightning Type CaseIntake_Photo_Preview). */
public with sharing class CaseIntake_PhotoPreview {
    @AuraEnabled public String title;
    @AuraEnabled public String contentDocumentId;
    @AuraEnabled public String contentVersionId;
    @AuraEnabled public String fileType;
    @AuraEnabled public String uploadedAt;
    @AuraEnabled public String imageUrl;
}
