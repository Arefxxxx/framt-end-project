# Screen atlas · Insights, attention & settings

[Review index](../README.md) · W = Windows; A = Android. See [interaction rules](../interaction-rules.md) for period, money, cost coverage, save and recovery semantics. A drill-down carries the exact dates, filters and business scope; Back restores scroll/selection. Charts always have an equivalent values view.

## Reports

### F01 · Report library — choose a business question
- **Layout:** W two text-led groups, “Activity” (sales, purchases, expenses) and “Performance” (profit & loss, product profitability, trends & comparisons), each with a one-sentence question and unit of analysis. A sectioned list, not six decorative tiles. Period context at top.
- **Actions/navigation:** **Open report** → F02–F07; choose reporting period to pass through; return to Overview. Search is unnecessary for six named reports.
- **States:** Empty business = reports still available with a no-activity explanation; no permitted reports = hide destination / G03. Loading = load workspace/report options; error = Retry context. **Checks:** valid period and access; do not show preview amounts from restricted reports.

### F02 · Sales report — explain net sales
- **Layout:** W net sales and units/transaction count labeled separately, sales-to-returns breakdown, time-series and date/product split with source links. A headline, “How calculated”, bucket rows and accessible values; expand a bucket to investigate. Show invoice amounts including tax only when clearly labeled separately from net sales.
- **Actions/navigation:** **Inspect contributing sales** → filtered S01/S03; adjust period/product/customer; change grouping (time/product) or View values. Use return-event dates in the selected period even if the original sale was earlier.
- **States:** Empty = no posted sales/returns in range, change period; loading = breakdown and rows separately; error = Retry, stale totals labeled. **Checks:** correct date range, scope and currency; exclude drafts/tax, account for discounts and returns exactly once. No cost data required to see revenue.

### F03 · Purchase report — explain supplier spending commitments
- **Layout:** W net purchases, bill/credit bridge and supplier rows with amount/share, link to original bills; A total then supplier summaries. Distinguish billed value from money paid and stock received; no mislabeled cost-of-sales chart.
- **Actions/navigation:** **Inspect supplier bills** → scoped U01/U03, select period/supplier, show credit contributors; Back restores report grouping.
- **States:** Empty = no posted bills/credits for range, widen dates; loading = scoped report; error = retain last success and Retry. **Checks:** net of credits/discounts, before tax; receipt-only events and service fulfillment do not create a second purchase.

### F04 · Expense report — find the categories driving cost
- **Layout:** W operating expenses total and category rows (amount, share, prior-range difference), then dated entries for selected category; A ordered category summaries with amount first, expandable evidence. Use aligned bars only when comparing valid nonzero values; labels suffice for small lists.
- **Actions/navigation:** **Inspect category entries** → E01 filtered by ID/range, row → E03; period/category/method filter, clear or compare to prior dates.
- **States:** Empty = no non-void expenses or no matches, distinguish both; loading = category aggregation; error = Retry selected region. **Checks:** exclude void/draft/purchase records, count corrected record once, no percentage with zero total/baseline, retain historical category identity.

### F05 · Profit & loss — reconcile the operating result
- **Layout:** W ledger-style statement: net sales, less attributable cost of sales, gross profit, less operating expenses, net profit; current/prior/difference columns; separate informational link to purchases (not deducted again). A stacked “How we got here” rows with signed value and subtotal rules; comparison is a disclosure. Basis note names dates, currency and posted-event treatment.
- **Actions/navigation:** **Inspect a driver** → F02/F04 or cost-contribution lines linked to S03/I06; if coverage incomplete, **Review missing costs** opens affected sale-line list within this report. Change period, compare, Back to H01 breakdown.
- **States:** Empty = no posted activity with known zero and link to change dates; missing cost = show known revenues/expenses, label profit “Cost data incomplete”, never a fabricated profit. Loading = reserve rows without zero flash; error = Retry failed contributor and mark dependent totals unavailable. **Checks:** same range/currency for all terms, distinguish missing cost from actual zero, no margin percentage with zero net sales.

### F06 · Product profitability — identify contribution, not just popularity
- **Layout:** W sortable product/service ledger: net sales, attributable cost, gross contribution, margin %, quantity in product unit and coverage; A item rows with contribution/coverage, detail disclosure for arithmetic. Unknown margin sorts separately as unknown, not last-place zero. This is before unallocated operating expenses.
- **Actions/navigation:** **Inspect contribution** → selected product's contributing line list then S03; open P02, filter by category/product/period, sort by amount or margin. Back restores rank and item.
- **States:** Empty = no sold lines for period; partial = affected item visibly incomplete while unaffected items remain usable; loading = run scoped read; error = Retry, no unqualified ranking from partial data. **Checks:** original line prices, returns and cost snapshots, per-item unit, no margin % for nonpositive net sales or unknown costs; no historical recosting from P03.

### F07 · Trends & comparisons — compare like periods
- **Layout:** W select metric (net sales default; net purchases, expenses, net profit if known), one measured series plus optional labeled dashed prior series, adjacent difference and aligned bucket-value table. A metric/period selectors, single trend with persistent selected value, accessible paired bucket rows instead of side-by-side mini charts.
- **Actions/navigation:** **Compare periods** toggles preceding equal-length date range with both ranges visible; change metric/period, switch Plot/Values, open F02–F05 for selected range or bucket. No predictive projection.
- **States:** Empty = no activity, change period; absent/zero baseline = “No comparison” or absolute difference with no percent; loading = refresh values without losing chosen metric; error = Retry failed series, do not draw continuous lines across missing coverage. **Checks:** same currency, metric, business timezone and comparable bucket labels; mark partial current/boundary buckets. Do not call increased expense a profit improvement.

## Notifications

### N01 · Notification center — triage exceptions
- **Layout:** W list with Unread/All and severity/type filters, rows of icon + severity word, title, location/related feature, date and read state; optional detail pane. A dated list with unread semantics, filter sheet, no swipe-only action. Order critical unresolved first, then warning/info by date.
- **Actions/navigation:** **Review alert** → N02; mark one read/unread via row action; “Mark shown as read” explicitly states filtered count and affects that scope, offer undo. Open related record only where accessible. Dashboard links may prefilter stock/current issues.
- **States:** Empty = “No notifications yet”; empty unread = “You're all caught up” with View all; loading = read local alerts/counts; error = Retry list or revert failed read-state write with message. **Checks:** visible business/role only; marking read never resolves a stock problem, acknowledge/resolve only from source facts.

### N02 · Alert detail — understand urgency and act at the source
- **Layout:** W severity, event time, description, source snapshot and “Current state” beside contextual action; A severity/title, affected record and location, evidence vs current values, one clear next action. Mark read on successful detail display, not while opening a failed record.
- **Actions/navigation:** **Open related task** with exact scope (below); mark unread and return to N01; view history or local changes. If condition is no longer present, show “No longer active”, historical reason and View record instead of a stale fix action.
- **States:** Empty optional note = omit; source removed/restricted = retain permitted alert text + safe return, no dead button. Loading = read alert then current evidence; error = show dated snapshot, Retry current state; no mutation on uncertain facts. **Checks:** alert/source access, scope, active status, “Sample” label for fixture-only synthetic events.

| Alert type | Severity/description | Contextual action |
|---|---|---|
| Low stock | Warning, available vs location threshold and unit | Review stock → I02 item + warehouse |
| Expiring lot | Warning, days remaining + actual expiry | Review lot → I02 item + warehouse + lot |
| Expired lot | Critical, expired date and affected quantity | Review expired lot → I02; explicit write-off only through I03 |
| Unusual expense | Warning, dated comparison basis; sample where simulated | Review expense → E03 or exact category/range F04 |
| Important stock change | Info/warning, before → after + reason/reference | Inspect movement → I06 |
| Failed synchronization | Warning/critical as recorded; clearly identified sample in mock log | Review local change → G02, not a pretend server retry |
| Pending action | Info/warning, e.g., bill received only in part | Review remaining receipt → U03 with eligible lines |

## Smart recommendations (sample evidence only)

### K01 · Recommendations — select a useful suggestion
- **Layout:** W prioritized list (High/Medium/Low), title, brief evidence, business area, as-of date and explicit “Sample recommendation”; A one readable row per suggestion, priority and suggested next verb. Active/Dismissed filter; no confidence gauges or fabricated savings totals.
- **Actions/navigation:** **Review suggestion** → K02; filter priority/type; dismiss with undo or restore from Dismissed. Dashboard shows at most the highest-priority relevant active sample. Hide irrelevant stock/recipe items in service-only workspaces.
- **States:** Empty = “No sample suggestions for this workspace”, not a live all-clear; filtered empty = reset filter. Loading = read labeled fixture records; error = Retry local read/write; do not synthesize new claims on failure. **Checks:** required evidence/source/date, feature and role access, deterministic priority ordering (priority then date).

### K02 · Recommendation detail — judge evidence before acting
- **Layout:** W title, priority, explicit sample label, “Why this appeared” (values, units, period, source), “Potential benefit” in conditional language and “Suggested action”; A same sections in reading order, action after evidence. Separate snapshot from current stock/prices; do not claim a real AI engine.
- **Actions/navigation:** **Review [specific next step]** → contextual record/report or prefilled editable draft; secondary inspect evidence, dismiss/restore, Back. Examples: fast sales → F02 scoped item; excess/near-expiry/replenishment → I02 scoped location; material waste → I07/R05; higher supplier price → contributing U03/F03; expense growth → F04. Replenishment can prefill U02, never auto-post/order.
- **States:** Empty evidence/unavailable source = “Not enough evidence to act”, no write CTA; loading = read current eligible source; error = retain dated sample explanation, Retry lookup. **Checks:** scope, recency and permissions before offering action; mark stale if facts changed. Opening or dismissing a suggestion has **no** financial or stock effect and is not proof of benefit.

## Settings

### T01 · Settings hub — separate personal choices from business policy
- **Layout:** W grouped settings index + selected page in a pane when space permits; A grouped rows → full-page detail. Personal: Profile, Language & region, Appearance, Notifications, Account; Workspace: Business, regional defaults, Warehouses, Team, Roles. Regional links open the relevant group in T04.
- **Actions/navigation:** **Open setting** → T02–T10/W01; Back returns to selected group. Show role and read-only explanation where viewing policy is useful; do not display unauthorized admin controls.
- **States:** Empty optional group = omit; loading = resolving current identity/role first; error = Retry, no assumed Owner fallback. **Checks:** recheck role on detail entry. No form submission on this hub.

### T02 · Profile — edit display identity
- **Layout:** W short form with display name, read-only account identifier/email and role; A stacked form, initials avatar, no decorative upload requirement. Account identity changes are not implied by changing a display name.
- **Actions/navigation:** **Save profile** stays here with updated header/feedback; Account settings → T07; Cancel restores previous values or returns. Historical posted actor snapshot remains unchanged.
- **States:** Empty optional detail = “Not set”; loading = read profile/save; error = preserve edits and Retry. **Checks:** valid name, own profile only; no renaming a role via this screen.

### T03 · Business information & capabilities — configure the operating workspace
- **Layout:** W business name/type and feature switches with impact text for stock and recipes, first/default location link, region summary; A sections with “What changes?” detail before high-impact choices. Non-owners see permitted information read-only.
- **Actions/navigation:** **Save business changes**; enable stock with first warehouse fields or choose an active existing one; manage warehouses W01; enable recipes once tracking exists. Turning off a capability previews affected navigation and requires confirmation, not deletion.
- **States:** Empty location = first-location setup; loading = read profile + dependencies; error = retain settings and explain blocking stock/formulas/drafts or persistence failure. **Checks:** owner, name/type valid; recipes require stock; disallow disabling stock with stock balances, outstanding receipt obligations or dependent drafts/formulas. Preserve history; if disabling would conceal required history, keep capability read-only/visible rather than destroy access.

### T04 · Language, currency & dates — see the effect before saving
- **Layout:** W Personal group (English/فارسی, short/long date) and Owner business group (base currency, named timezone, reporting calendar, week start); live amount/date/period preview. A separate grouped pickers, two sample rows (“Amount”, “This month includes…”). Read-only currency with reason when money records exist.
- **Actions/navigation:** **Apply preferences** atomically changes relevant settings while preserving route/draft; Cancel discards preview. Timezone/reporting boundary change requires review of prior vs proposed range. Language changes direction and formatting, not business currency/history.
- **States:** Empty = inherited setup defaults labeled; loading = restoring/saving options; error = unsupported choice or local write failure, retain old applied settings, Retry. **Checks:** supported locale/currency/calendar/timezone, active role for workspace edits, currency lock after first priced/valued record or money draft. No exchange-rate conversion. Jalali/Gregorian and digits follow [format rules](../interaction-rules.md).

### T05 · Appearance — choose a comfortable contrast scheme
- **Layout:** W radio list Light / Dark / System plus small real-content preview (text, input, amount); A labeled choice rows and preview. A workspace starts Light; System follows device preference if chosen.
- **Actions/navigation:** **Apply theme** stays on the same route and confirms; Cancel reverts preview. Use shared tokens for all states including charts and overlays; no independent per-feature themes.
- **States:** Empty = Light default, not a blank view; loading = read preference before final palette; error = old theme remains on failed persistence, Retry. **Checks:** one supported option, respect text scale/contrast/reduced-motion settings rather than resetting them.

### T06 · Notification preferences — control optional in-app signals
- **Layout:** W feature rows with explicit enabled/disabled setting and explanation; A grouped switches for stock warnings, expense insights, informational movements and sample suggestions. Critical integrity/expired-stock notices identified as always available in-app, not a disabled mystery switch.
- **Actions/navigation:** **Save preferences**; restore defaults after preview; view Inbox N01. Applies to future optional in-app notices/overview suggestions for this user, not a mass deletion of old records. No push, SMS or email promise.
- **States:** Empty optional categories (capability off) = explain dependency; loading = load/save preferences; error = retain previous applied state and user's edits. **Checks:** honour mandatory notices and scoped capabilities; one preference per category, no controls for nonexistent delivery channels.

### T07 · Account & session — leave safely or exercise recovery
- **Layout:** W demo identity/role, session description, pending-local count with G02 link, recovery and sign-out actions; A same as grouped rows with separated sign-out button. Explain local device data is retained and local resume is not secure authentication.
- **Actions/navigation:** **Sign out** → confirm active profile/pending changes → A01; Change demo password → A05 reset flow; view local changes G02. Clear navigation/session-only credentials, not business records or the pending log.
- **States:** Empty pending = “No pending changes”; loading = determine local count/end session; error = cannot end session safely, stay here and Retry. **Checks:** guard active dirty tasks and in-flight writes before sign-out. No account deletion or real identity management in this mock.

### T08 · Team directory — review workspace access
- **Layout:** W member list (name, identifier, role, active/disabled); A member rows with role and status text. Label local demo memberships explicitly. Owner manages; Manager may inspect role assignments without mutating them.
- **Actions/navigation:** **Add local member** → T09 for Owner; select member → T09 edit/read-only; roles reference → T10; filter active/disabled. Do not present an “Invite sent” status without a real service.
- **States:** Empty others = owner row + “No additional members”; loading = memberships scoped to workspace; error = Retry without exposing cached data from a different workspace. **Checks:** never allow a no-owner state; check access before listing identifiers.

### T09 · Member editor — assign one defined role
- **Layout:** W name, identifier/email, role selector with short capabilities preview, status; A stacked fields and “What this role can do” disclosure. Editing current owner calls out continuity of ownership.
- **Actions/navigation:** **Save local member** → T08 updated row; compare roles T10 and return with draft intact; disable/reactivate with named confirmation and impact summary; Cancel. Manager read-only mode has View role as primary.
- **States:** Empty = choose role, no default owner privilege; loading = active roles and member revision/save; error = duplicate local identifier/member changed, keep draft and explain repair. **Checks:** Owner only to write, name/email and one allowed role, unique membership; cannot disable/demote the last active Owner. No account invite, email or assertion of server access.

### T10 · Roles & permissions — understand the UI boundary
- **Layout:** W comparison matrix with actions grouped by Catalog, Stock, Documents, Reports and Team; columns Owner, Manager, Accountant, Inventory Manager, Salesperson, cells labeled Manage / View / Scoped / None. A choose role, then grouped capability rows (not a horizontally scrolled matrix). Text explicitly says backend authorization is separate.
- **Actions/navigation:** **Inspect role** → scope explanation/examples aligned with the [role policy](../README.md); return to T09/T08 or settings. This is a fixed role catalog, not a custom policy editor; role assignment happens in T09.
- **States:** Empty selection = current role or first permitted reference role; loading = local policy labels; error = “Role information unavailable”, Retry; no optimistic new permissions. **Checks:** one of five supported roles, current effective role still valid, read-only policy here. Hidden financial data is also absent from tooltips, semantics and deep links.

**Content of the role matrix** (proposed effective scope, not a backend access-control list). Manage includes the named screens' write guards, not an unrestricted delete. Personal preferences are available to every role.

| Capability | Owner | Manager | Accountant | Inventory Manager | Salesperson |
|---|---|---|---|---|---|
| Catalog / categories | Manage | Manage | View incl. costs | Manage | Sellable items & prices only |
| Locations / movements | Manage | Manage | View | Manage | Availability only |
| Recipes / material use | Manage when enabled | Manage when enabled | View cost evidence | Manage when enabled | Available portions only |
| Sales / payments | Manage | Manage | View + record payments | None | Create/view own; initial payment only |
| Purchases / receipts | Manage | Manage | View + record payments | View receiving lines + receive | None |
| Post a sales or purchase return | Yes | Yes | No | No | No |
| Expenses / expense categories | Manage | Manage | Manage | None | None |
| Customers / suppliers | Manage | Manage | View | View suppliers | Manage customers; own sales history only |
| Financial reports | View | View | View | None (stock reports instead) | None (own sales summary instead) |
| Alerts / sample suggestions | Business scope | Business scope | Financial & stock evidence in scope | Stock & receipts | Own sales & stock availability |
| Business defaults / capabilities | Manage | View | View relevant defaults | View relevant defaults | View relevant defaults |
| Team assignments | Manage | View | None | None | None |

In restricted scopes, replace a forbidden primary action with a permitted inspection path (e.g. U03 **Receive remaining** for Inventory Manager), not a disabled payment button.
