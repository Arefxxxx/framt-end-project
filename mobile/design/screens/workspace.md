# Screen atlas · Entry, workspace & overview

[Review index](../README.md) · [Shared states and formatting](../interaction-rules.md) · W = Windows; A = Android. Primary actions are bold. In the mock experience “demo” stays visible during access and recovery. Do not ask someone to use a real account password. No remote identity or email service is assumed.

## Access and setup

### A01 · Welcome — choose a starting point
- **Layout:** W centered 480-wide welcome surface, business mark, single sentence of purpose, two entry choices and language selector; A leading-aligned title and stacked touch actions in a safe, scrollable column. No marketing carousel.
- **Actions/navigation:** **Create demo account** → A03; Sign in → A02; Open sample workspace → isolated, seeded H01 with “Sample workspace”; it must never replace an existing local business. If an existing local demo is found, “Resume local demo” returns to its setup step or workspace, clearly not an authentication check. Language changes apply here before entry.
- **States:** Empty = first visit, no Resume; loading = inspect local session, disable resume only; error = local workspace unreadable, Retry, never replace it with sample data. **Checks:** only resume a valid local session/profile; no input validation.

### A02 · Sign in — exercise account access
- **Layout:** W compact form, email, password with named show/hide toggle, visible public demo credential hint; A full-page form, autofill-friendly fields and Next/Done keyboard actions. Mark fixture credentials as demo-only.
- **Actions/navigation:** **Sign in** → pending A04, incomplete B01–B03, or intended workspace destination; Forgot password → A05; Create account → A03; Back → A01.
- **States:** Empty = blank fields with example email; loading = validate local demo credentials once; error = generic mismatch with retry/edit, storage failure separate. **Checks:** email present/plausible, password present; reject invalid fixture/session credentials, do not accept arbitrary input as a successful login.

### A03 · Register — establish a demo profile
- **Layout:** W single centered form: name, email, demo password, confirmation, clear demo-only notice; A same order, one field per row with scroll-to-error.
- **Actions/navigation:** **Create demo profile** → A04 verification; Sign in → A02; Back cancels without saving credentials. Demo credentials may be exercised within this running mock session; subsequent local resume is labeled as such.
- **States:** Empty = no prefilled personal data; loading = one local registration in progress; error = duplicate local email suggests Sign in, failed write leaves fields in the open form. **Checks:** name, plausible email, demo password ≥ 8 characters, confirmation matches; no persistent password/code draft or logs.

### A04 · Verify — complete registration or reset challenge
- **Layout:** W narrow code form with purpose, masked destination and explicit “Demo code · no email sent”; A one pasteable code field (not six focus traps), numeric keyboard and a visible Back action.
- **Actions/navigation:** **Verify code** → B01 on registration, A06 on reset; Generate new demo code invalidates the prior challenge; Change email goes back to A03/A05 without posting changes.
- **States:** Empty = awaiting six digits, announce how to obtain the demo code; loading = checking/replacing challenge, prevent duplicate checks; error = wrong/expired code, keep destination, offer new challenge. **Checks:** normalize digits and require six; verify against the active local challenge and its purpose, not just length.

### A05 · Request password reset — begin recovery demo
- **Layout:** W one email field with demo explanation; A full page with inline help. No claims about a real account or delivery.
- **Actions/navigation:** **Start demo reset** → reset-purpose A04; Back to sign in → A02. Generic acknowledgement, independent of whether a real account exists.
- **States:** Empty = email entry; loading = creating local demo challenge; error = challenge unavailable, retain email and Retry. **Checks:** plausible nonblank email; show the public demo identity for an end-to-end test rather than exposing a directory.

### A06 · Reset password — finish recovery demo
- **Layout:** W new demo password + confirmation and visibility controls; A stacked, keyboard-safe fields and submit. Explain that any change is to the in-memory demo session only.
- **Actions/navigation:** **Set demo password** → A02 with success message; Cancel → A02. Never sign the user into a real account or send a confirmation email.
- **States:** Empty = blank new values with requirements; loading = applying reset once; error = expired/missing verification, restart at A05, or retry a transient local error. **Checks:** valid reset challenge, minimum length and matching confirmation; clear secrets on leaving.

### B01 · Business identity — make the workspace relevant (step 1 of 3)
- **Layout:** W centered form with labeled step index, name, searchable business type and a short explanation of optional stock/recipe features; A step title + full-width fields. Types include retail, food, bakery, workshop, manufacturing, distribution, services and Other.
- **Actions/navigation:** **Continue** → B02; Back to verified profile / Save & leave resumes B01. Suggest capabilities based on type, never mandate recipes for a restaurant or disable them for a workshop.
- **States:** Empty = no assumed business name/type; loading = restoring/saving non-secret setup draft; error = keep entries, Retry, do not advance on failed save. **Checks:** name 1–100, choose type, optional description for Other.

### B02 · Regional defaults — understand dates and money (step 2 of 3)
- **Layout:** W form + live example of amount, date and week boundary; A stacked language, currency, business timezone, reporting calendar and week-start pickers; suggested defaults grouped under “Review regional details”. Labels distinguish personal display language from business boundaries.
- **Actions/navigation:** **Continue** → B03; Back → B01 with draft. Changing language mirrors the *same* step, with examples updated, not a restart.
- **States:** Empty = offer explicit suggestions; loading = preparing local choices or saving draft; error = local options/read unavailable, retain selected valid options and Retry. **Checks:** choose supported currency, valid named timezone, calendar, week start and language. Do not infer currency from language.

### B03 · First location & review — open the workspace (step 3 of 3)
- **Layout:** W “Track stock now / Set up later”, first warehouse name and optional location note; optional recipe toggle; read-only review beside form with Edit links. A stacked choices, conditional fields and concise review before final button. Explain that recipes require stock tracking.
- **Actions/navigation:** **Open workspace** saves business, preferences and optional initial warehouse together → H01 first-use state. Edit identity/region → B01/B02 then return to review; Back → B02. Delayed stock setup is accessible via W01/T03 later.
- **States:** Empty = no warehouses yet, suggested editable first name only if tracking; loading = restoring draft or creating workspace; error = keep review, no partial workspace or duplicate warehouse, Retry. **Checks:** previous steps valid; initial active warehouse name required if tracking; recipes require a location and explicit opt-in. Single final submission.

## Shell utilities

### G01 · More / All destinations — find an infrequent task
- **Layout:** W expanded menu from compact sidebar, groups matching native navigation; A More root with business identity, grouped labeled rows, settings and local status. No duplicate grid of large icons.
- **Actions/navigation:** **Open destination** → its root; secondary search within permitted destinations, Clear query, Settings and G02. Phone roots that already have a tab activate that tab instead of duplicating its stack.
- **States:** Empty = no match, Clear search; loading = restore business/role before showing restricted links; error = Retry workspace context, no speculative admin menu. **Checks:** recheck role/feature flags; no data entry beyond search.

### G02 · Local changes — understand what is saved
- **Layout:** W local-state explanation and ledger of pending edits (operation, reference, time, status); A status banner then chronological rows with reference and status text. Separate sample synchronization issues from actual local failures.
- **Actions/navigation:** **Open related record** where permitted; filter by Pending integration / Needs review; Retry only an actual failed local read/write with a retained draft. Back returns to invoker. No “sync now” or delete-the-queue shortcut in a mock workspace.
- **States:** Empty = “No pending local changes”, not “Server up to date”; loading = read local log; error = retain cached entries with as-of time, Retry. **Checks:** valid scope/reference; missing target → G03; credentials and raw request bodies never appear.

### G03 · Destination unavailable — recover safely
- **Layout:** W inline message in shell (or entry frame if signed out); A standard page with Up, plain heading and a safe destination. Distinguish unknown page, missing record and disabled capability when safe; restricted links disclose no record details.
- **Actions/navigation:** **Back to [permitted section]** or Overview; enable a disabled optional capability in T03 only if permitted; retry transient resolution, sign in if the session expired. Never loop back to the same broken link.
- **States:** Empty = missing/unknown target is the content; loading = resolving access/identity before rendering; error = cannot read workspace, Retry or return to Welcome without deleting local work. **Checks:** validate destination parameters and business/role before displaying any record.

## H01 · Business overview — decide what to do next

**Question order:** How did the business perform in this period? Is anything time-sensitive now? Which record explains the result? Start with two figures, one plot and one action, not four colored KPI tiles. The result should read as one working page.

### Windows composition

At C ≥ 1000 use roughly 2:1 content columns (attention column ≥ 280). The financial band spans both. At narrower C stack regions in reading order; keep alert count near the heading. The sidebar and app utilities belong to the shell and are not repeated inside Overview.

```
Overview                          [This month · dates]   [New sale ▾]
Business name · reporting timezone
──────────────────────────────────────────────────────────────────────
Net sales                 Net profit            Financial breakdown ▾
amount · prior dates      amount or cost note
──────────────────────────────────────────────────────────────────────
Sales trend · net, excl. tax               Needs attention · as of now
line, labeled axes, selected date          expired / low stock by location
View values   Open sales report            highest-impact alerts → Inbox
──────────────────────────────────────────────────────────────────────
Recent activity · selected period          Suggested next step · Sample
reference   party   event   amount         evidence, priority, Review →
```

- Title and resolved period stay visible when sections refresh. Primary **New sale** for Owner/Manager/Salesperson; adjacent split menu exposes permitted New purchase / Record expense / Receive stock. For Accountant primary = Record expense; Inventory Manager = Receive stock. Never place six equal create tiles on the canvas.
- **Net sales** is the lead figure. **Net profit** is secondary with an explicit cost-coverage state. Breakdown reveals net purchases, operating expenses and cost of sales with links to their period-matched reports. Each delta names its basis or says “No comparison”. The band is not a cash-balance display.
- **Trend:** net sales by the period's buckets, one series and one unit. Select a point for date/value; View values gives the same information without color, hover or a chart. Open report carries the exact range; a selected bucket can open filtered sales. Trend is informational, not a decorative sparkline.
- **Needs attention:** up to three unresolved, permitted alerts, highest severity then most recent, including critical non-stock alerts. Show item + warehouse, quantity vs threshold or lot + expiry, action (“Review stock”, not “Fix now”). Group repeats on the same stock/lot; View all → N01. Stock facts are **current**, not filtered to the financial month.
- **Recent activity:** up to five most recent permitted, posted sales, purchases, expenses, returns or movements in range. Show event type, date, reference, counterparty/location, signed amount **or** quantity/unit for a stock-only event. Open the actual detail, never a generic search page. “See history” launches the relevant section via a labeled type menu; no fictitious consolidated cash sum.
- **Suggested next step:** at most one permitted, non-dismissed K01 item. Show “Sample recommendation”, evidence date, benefit in words and Review → K02. No AI score, auto-purchase, or dashboard carousel. Hide this slot entirely when there is no relevant suggestion.

### Android composition

```
Business name                              [Inbox · unread]
Overview
[This month · resolved dates]           [New sale] [More actions]
Net sales  ·  comparison
Net profit ·  amount or cost note     [Financial breakdown]
[Critical attention summary, only if urgent → affected record]
Sales trend   ·   View values
Needs attention · 1–2 rows             View all
Recent activity · 3 rows               See history
Sample recommendation                  Review
──────────────── bottom destinations ────────────────
```

Place the critical shortcut **before** the chart when an unresolved critical event exists; the attention list does not repeat that row. Period selection opens a sheet with explicit Apply for custom dates. At narrow width/large text, stack header actions and figures; never clip currency. Trend taps expose a persistent value row (not a hover tooltip). Activity is a list, no desktop column headers. Preserve scroll when returning from an alert or sale.

### Actions, roles, states and checks

- **Primary:** create the most frequent permitted operation. **Secondary:** change period, expand breakdown, inspect trend values, open matching report, open record/alert/recommendation, or open Inbox. Back from a drill-down restores H01 period and expanded state. Custom dates validate before applying.
- **Scoped variants:** Owner/Manager/Accountant see eligible financial details. Salesperson sees **My net sales / My sale count**, own transactions and available-stock warnings, no profits or aggregate report links. Inventory Manager sees **Low-stock lines / Expiring lots** and scoped movements/capacity, not a sales chart or profit band. If stock is off, omit stock warnings and offer setup only to an eligible user.
- **Empty workspace:** “No posted activity yet” with one relevant start action (e.g., Add a product or service → P03 for owner); quiet “No stock alerts” when coverage is known. No seeded sales inserted into a newly registered business. **Empty period:** keep period selector, known zero activity, Change period; do not suggest the entire business is empty.
- **Loading:** independent placeholders for figures, trend, inbox and activity; cached sections remain usable. **Error:** a failing section shows its own Retry; others remain actionable. Missing cost → “Cost data incomplete” with F05 details; missing stock read ≠ “No stock alerts”. **Validation:** verify source, period, currency, warehouse and eligible role before navigation/aggregation. Outdated evidence opens detail with an as-of notice, never an automatic write.
