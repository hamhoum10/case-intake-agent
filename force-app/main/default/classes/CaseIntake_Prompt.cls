/**
 * Calls a Prompt Builder template that takes an image File input, and returns the raw text.
 * Tests set mockResponse because ConnectApi cannot run in Apex tests.
 */
public with sharing class CaseIntake_Prompt {
    @TestVisible
    private static String mockResponse;

    public static String run(String templateApiName, String contentDocumentId, Map<String, String> textInputs) {
        if (Test.isRunningTest()) {
            return mockResponse;
        }
        Map<String, ConnectApi.WrappedValue> params = new Map<String, ConnectApi.WrappedValue>();
        ConnectApi.WrappedValue photo = new ConnectApi.WrappedValue();
        photo.value = new Map<String, String>{ 'id' => contentDocumentId };
        params.put('Input:Photo', photo);
        if (textInputs != null) {
            for (String key : textInputs.keySet()) {
                ConnectApi.WrappedValue v = new ConnectApi.WrappedValue();
                v.value = textInputs.get(key);
                params.put('Input:' + key, v);
            }
        }
        ConnectApi.EinsteinPromptTemplateGenerationsInput input = new ConnectApi.EinsteinPromptTemplateGenerationsInput();
        input.inputParams = params;
        input.isPreview = false;
        input.additionalConfig = new ConnectApi.EinsteinLlmAdditionalConfigInput();
        input.additionalConfig.applicationName = 'PromptTemplateGenerationsInvocable';
        ConnectApi.EinsteinPromptTemplateGenerationsRepresentation output =
            ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(templateApiName, input);
        if (output == null || output.generations == null || output.generations.isEmpty()) {
            return null;
        }
        return output.generations[0].text;
    }

    /** Pulls the first {...} block out of a model reply and parses it. */
    public static Map<String, Object> parseJson(String text) {
        if (String.isBlank(text)) {
            return new Map<String, Object>();
        }
        Integer start = text.indexOf('{');
        Integer finish = text.lastIndexOf('}');
        if (start < 0 || finish <= start) {
            return new Map<String, Object>();
        }
        try {
            return (Map<String, Object>) JSON.deserializeUntyped(text.substring(start, finish + 1));
        } catch (Exception e) {
            return new Map<String, Object>();
        }
    }

    public static String str(Map<String, Object> m, String key) {
        Object v = m.get(key);
        return v == null ? '' : String.valueOf(v).trim();
    }
}
