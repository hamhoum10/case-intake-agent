# Product Case Intake: Client Demo Script

**Length:** about 10 minutes · **Org:** your Agentforce dev org (`my-org`)
**Photos:** `demo-kit/photos/` (illustrations made for the demo, not real photographs)

---

## Before the meeting (5 minutes)

1. Log in to the org in Chrome and switch to **Lightning**.
2. Open these in separate browser tabs:
   - **Files** (App Launcher → Files)
   - **Cases** → list view **Product Intake Cases**
   - **Product Service Catalog** (App Launcher → Product Service Catalog)
3. Open the `demo-kit/photos` folder in Windows Explorer so you can drag files.
4. Click the **Agentforce** icon (top right) and select **Product Case Intake**.
   Send "hi" once to warm it up, then start a new conversation.
5. Upload the photos **during** the demo, not before. The agent looks for
   photos uploaded in the last 30 minutes.

---

## The story

> "A field technician is on site with a customer whose generator has a
> problem. Instead of filling in a long case form, they talk to the agent,
> snap a photo of the receipt and the problem, and the case is created with
> the right product, issue and service already filled in."

---

## Part 1: Show the end result first (1 minute)

Open **Cases → Product Intake Cases**.

- Point at the columns: **Product, Area, Issue, Proposed Service**.
  "Every one of these was created by the agent from photos."
- Open **00001028 – Riverside Medical Center** (Escalated, High).
  Show the **Product Intake** section and the photo under **Files**.

## Part 2: Live case creation (6 minutes)

| # | You do / type | What the agent does |
|---|---------------|---------------------|
| 1 | Type: **"I need to open a case for one of our generators"** | Asks for a proof-of-purchase photo |
| 2 | Upload `01-receipt-genwatt-diesel-10kw.jpg` in **Files** and name it **Receipt Powerhouse**. Type: **"Yes, I uploaded it, it's called Receipt Powerhouse"** | Reads the receipt: **GenWatt Diesel 10kW**, bought **2026-03-14**, and matches the product. Asks for problem photos |
| 3 | Upload `10-problem-fuel-leak.jpg` and name it **Generator leak photo**. Type: **"Done, it's called Generator leak photo"** | Recap: **Fuel System · Fuel leak · Fuel line and seal replacement** |
| 3b | *(Optional)* Type: **"Show me the photo called Generator leak photo"** | Shows the photo as an image card in the chat, with an **Open file** link |
| 4 | *(Optional wow moment)* Type: **"Change the issue to radiator or coolant leak"** | Shows the product's issue list and updates the area and service from the catalog |
| 5 | Type: **"Actually, keep the fuel leak. Confirm."** | Shows a confirmation card |
| 6 | Click **Confirm** (or type "yes") | Creates the case and replies with the case number |
| 7 | Refresh **Product Intake Cases** and open the new case | All fields filled in, both photos attached |

**Talking points while it works:**
- The proposed service always comes from **your service catalog**. The AI
  can't invent one, and the Apex code rejects anything not in the catalog.
- The case is only created after an explicit confirmation from the user.
- The catalog is an ordinary Salesforce object that admins maintain
  (show the **Product Service Catalog** tab).

## Part 3: Robustness (optional, 2 minutes)

- **Wrong photo:** upload `17-unrelated-flat-tyre.jpg` as the problem photo.
  The agent says it doesn't match any known issue and asks for a better photo
  or a description. It doesn't guess.
- **No receipt:** start a new conversation, answer **"No, it's a GenWatt
  Propane 500kW"** and continue with `15-problem-housing-damage.jpg`.
- **Several problems:** upload two problem photos, e.g.
  `12-problem-controller-fault.jpg` and `11-problem-burnt-wiring.jpg`.
  The agent analyzes each one and asks which issue the case is about.

---

## Photo kit

| File | Use it for | Expected result |
|------|------------|-----------------|
| `01-receipt-genwatt-diesel-10kw.jpg` | Main demo receipt | GenWatt Diesel 10kW, 2026-03-14 |
| `02-receipt-genwatt-propane-500kw.jpg` | Extra receipt | GenWatt Propane 500kW |
| `03-receipt-genwatt-gasoline-300kw.jpg` | Extra receipt | GenWatt Gasoline 300kW |
| `10-problem-fuel-leak.jpg` | Main demo problem | Fuel System · Fuel leak |
| `11-problem-burnt-wiring.jpg` | | Electrical Panel · Burnt or damaged wiring |
| `12-problem-controller-fault.jpg` | | Control Panel · Display or controller fault |
| `13-problem-battery-corrosion.jpg` | | Battery · Battery corrosion or failure |
| `14-problem-coolant-leak.jpg` | | Cooling System · Radiator or coolant leak |
| `15-problem-housing-damage.jpg` | | Enclosure · Physical damage to housing |
| `16-problem-exhaust-soot.jpg` | | Exhaust · Excessive smoke / soot |
| `17-unrelated-flat-tyre.jpg` | "Wrong photo" demo | No match, so the agent asks for a better photo |

All of these except 12 were checked against the live AI before the demo (files 01–03,
10, 11, 13–17). They gave the expected result with high confidence.

---

## If something goes wrong

| Symptom | Fix |
|---------|-----|
| "No photos uploaded in the last 30 minutes" | Say **"look back 120 minutes"**, or upload the photo again |
| Agent picks the wrong photo | Say the exact file title: **"use the one called …"** |
| A response is slow (10–20 s) | Normal: the photo is being analyzed. Talk about the catalog meanwhile |
| Agent not in the Agentforce panel | The user needs the **Product Case Intake Access** permission set |
| Case fields not visible on the record | Make sure you're on the **Case Layout** page layout (System Administrator) |

---

## After the demo: reset

Delete the case(s) you created live, plus the photos you uploaded, from **Files**.
The 5 example cases (00001026–00001030) and the demo accounts stay in place
for the next demo.

To rebuild the example data from scratch, run from the project folder:

```powershell
bash scripts/demo/make-past-cases.sh
```

It needs the photo ids in `.sfdx/tmp/past-photo-ids.txt`. Upload the photos
with `scripts/demo/upload-photo.sh` first.
