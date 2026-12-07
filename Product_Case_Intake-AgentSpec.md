# Agent Spec: Product_Case_Intake

Status: **Approved and built (draft agent, not yet published)**
Target org: `my-org` (Developer Edition org with Agentforce, API 68.0)

## Purpose & Scope

An employee agent that creates a product-support Case through conversation.
It reads an optional proof-of-purchase photo to identify the product, reads
one or more problem photos to identify the issue and the affected area, and
proposes a service from a product-specific catalog. It shows a recap the user
can change or confirm. The Case is created only after confirmation, with the
photos attached.

Out of scope: editing or closing existing cases, scheduling the service,
customer-facing channels.

## Conversation Flow

1. User: "I want to create a case."
2. Agent asks: "Do you have a photo of the proof of purchase?"
   - **Yes:** the user uploads it. The agent reads the product name from it and
     matches it to a Product in Salesforce.
   - **No:** the agent asks for the product name and matches it the same way.
3. The agent loads that product's catalog of known issues, areas and services.
4. The agent asks for one or more photos of the problem. For each photo it
   identifies the issue and the area, using only the issues and areas in that
   product's catalog.
5. The agent picks the matching service from the catalog and shows a recap:
   **Product · Area · Issue · Proposed service · Photos attached**.
6. The user can **change** any field (the agent re-checks it against the
   catalog), **confirm**, or **cancel**.
7. On confirmation the agent creates the Case, attaches all photos and
   replies with the Case number.

## How Photos Reach the Agent

It's not confirmed that a photo attached in the Agentforce chat panel is
passed through to an agent action. So the design doesn't depend on it:

- The user uploads the photo to Salesforce Files (the Files tab, or the
  upload button in the panel if the org supports it), then tells the agent
  it's uploaded.
- `get_recent_photos` lists the **current user's** image files uploaded in
  the last 30 minutes, and the agent asks which one is which if it's unclear.
- If chat attachments do reach actions in this org, the same actions take
  the attachment's ContentDocument Id directly. No redesign is needed.

## Behavioral Intent

- The proof of purchase is optional. Problem photos are required: at least
  one, and more are allowed.
- Issue, area and service always come from the product's catalog. If the
  photo doesn't match anything in the catalog, the agent says so and asks the
  user to describe the problem or pick from the catalog options. It never
  invents a service.
- The agent never creates a Case without an explicit "confirm" after the
  latest recap. Any change triggers a new recap.
- Off-topic requests get a short redirect to case creation.

## Data Model (NEEDS CREATION — the org has no custom objects today)

**`Product_Service_Catalog__c`**: one row per product + area + issue.

| Field | Type | Notes |
|-------|------|-------|
| `Product__c` | Lookup(Product2) | 17 Product2 records already exist |
| `Area__c` | Text(80) | e.g. "Screen", "Battery", "Hinge" |
| `Issue__c` | Text(120) | e.g. "Cracked screen" |
| `Recommended_Service__c` | Text(120) | e.g. "Screen replacement" |
| `Issue_Description__c` | Long Text | Visual cues to help the photo analysis |

**New fields on Case:** `Product__c` (Lookup Product2), `Issue_Area__c`,
`Issue_Type__c`, `Proposed_Service__c` (Text), and `Purchase_Product_Name__c`
(the text read from the receipt).

Plus a permission set `Product_Case_Intake_Access` granting these, and seed
catalog rows for a few of the existing products so the agent can be tested.

## Actions

All actions **NEEDS CREATION**. The user chose to generate new Apex and prompt
templates.

### get_recent_photos — `apex://CaseIntake_GetRecentPhotos`
- In: `minutes_back` (integer, default 30)
- Out: `photos` list[object] {contentDocumentId, title, createdDate}, visible

### show_photo — `apex://CaseIntake_ShowPhoto`
- In: `contentDocumentId` or `photoTitle` (both optional; neither = most recent upload)
- Out: `imageMarkdown` (markdown image, linked to the file's Lightning preview page so a click
  opens it full size, which the agent copies into its reply; this is what
  reliably shows the photo in the Lightning Agentforce panel), `photo`
  (`@apexClassType/c__CaseIntake_PhotoPreview`, bound to Custom Lightning Type
  `CaseIntake_Photo_Preview` → LWC `c/caseIntakePhotoPreview`; the runtime only renders this
  card occasionally, so it is kept as a bonus, not relied on), `found`, `message`
- Used whenever the user asks to see, show or preview a photo, at any stage.

### read_proof_of_purchase — `prompt://CaseIntake_Read_Receipt` (Flex, File input, image-capable model)
- In: `photo` (ContentDocument Id)
- Out: `promptResponse` (text): product name as printed, purchase date if visible

### get_product_catalog — `apex://CaseIntake_GetProductCatalog`
- In: `product_name` (string)
- Out: `product_id`, `product_name`, `match_confidence`, `catalog` list[object]
  {area, issue, service, description}, `candidates` (when the match is ambiguous)

### analyze_problem_photo — `prompt://CaseIntake_Analyze_Problem` (Flex, File input)
- In: `photo` (ContentDocument Id), `catalog_text` (the product's catalog as text)
- Out: `promptResponse`: best-matching area + issue from the catalog, a short
  description of what is visible, and a confidence level. Called once per photo.

### create_case — `apex://CaseIntake_CreateCase`
- In: `product_id`, `area`, `issue`, `proposed_service`, `description`,
  `photo_ids` (comma-separated ContentDocument Ids), `purchase_product_name` (optional)
- Out: `case_id`, `case_number`
- Creates the Case, then a ContentDocumentLink per photo.

## Subagent Posture & Architecture

One execution block, `start_agent case_intake`, set to **mixed**. Photo
analysis and the conversation are agentic. Creating the Case is the only
consequential step.

| Control | Why |
|---------|-----|
| `create_case` has `require_user_confirmation: True` | Confirmed consequence: the platform asks the user to confirm before the Case is created |
| `CaseIntake_CreateCase` rejects any area + issue + service not in the product's catalog | The service can never be invented |
| `CaseIntake_AnalyzeProblemPhoto` accepts only catalog area + issue and takes the service from the catalog | Same |

As built, the agent uses the platform confirmation instead of the
`recap_confirmed` variable from the draft spec. It has no variables:
product, issue, area and photos stay in the conversation history.

## Agent Configuration

- **developer_name:** `Product_Case_Intake`
- **agent_label:** Product Case Intake
- **agent_type:** `AgentforceEmployeeAgent` (used by internal employees,
  per your choice). No `default_agent_user`.
- **Language:** English replies (the org's UI is in French; say if replies should be in French).

## Open Questions for Approval

1. Data model above: OK, or do issues/areas/services already live somewhere else?
2. Proposed service as plain text, or should it link to `WorkType` (Field Service)?
3. Language: English or French?
