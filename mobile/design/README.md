# Business Management Platform · Interface specification

**Design review 01 · Proposed, not implemented**

Native Flutter for Windows and Android. English and Persian. One business workspace per local session. This is a review contract for the frontend, not a set of finished screens, an API contract, or a release claim.

## Product decisions for review

1. **Start with a decision, not a wall of metrics.** Overview answers “How are sales and profit doing?” and “What needs my attention?” Purchases and expenses are one disclosure away. An alert opens the affected stock at the affected location.
2. **A document and a movement are different things.** A purchase records a bill; a receipt changes stock. They may be entered together but cannot receive the same goods twice. A sale and a return retain their own histories.
3. **One catalog, different behavior.** Services have no warehouse or expiry fields. Recipes are opt-in. A recipe either makes finished stock in advance or uses materials at sale, never both for the same sale.
4. **Keep everyday entry short.** One editor per task; reveal discounts, tax, lots, and notes when relevant. Review the quantity, money, and location effects next to the final action. No separate wizard for every sale.
5. **Local truth, clearly named.** “Saved on this device” is not “Synced”. Sample accounts, evidence, and recommendations are labeled. No real invitations, payments, authentication, or AI are implied.
6. **Two native compositions.** Windows optimizes scanning, comparing, and keyboard entry. Android optimizes finding one record, completing one task, and returning to the same place. They share meaning and state, not a fixed grid.

## Read the specification

| Chapter | What to review |
|---|---|
| [Visual system and component library](design-system.md) | Exact themes, type, dimensions, iconography, control anatomy, financial lists, dialogs, focus and semantics |
| [Interaction and formatting rules](interaction-rules.md) | Shared screen states, draft handling, offline behavior, English/Persian input, periods, amounts, stock and reporting definitions |
| [Entry, workspace and dashboard](screens/workspace.md) | Welcome through setup, shell utilities, detailed dashboard compositions and drill-downs |
| [Catalog, warehouses, inventory and recipes](screens/catalog-and-stock.md) | Physical products vs services, locations, movements, discrepancies, formulas, capacity and consumption |
| [Sales, purchases, expenses and contacts](screens/transactions.md) | Document entry, receipt and return paths, payment status, counterparties and category management |
| [Insights, alerts, recommendations and settings](screens/insights-and-settings.md) | Seven report surfaces, inbox, sample evidence, account, regional controls and team roles |
| [Ten critical journey diagrams](journeys.md) | Entry → decision → save → evidence of success, with cancellation, failure and recovery paths |
| [Delivery order and acceptance checks](acceptance.md) | Vertical slices, concrete test cases, platform checks and release gates; none marked passed |

### Screen inventory at a glance

The four screen chapters specify **68 screen contracts**. Each identifies the job, Windows and Android composition, primary and secondary actions, where they go, and empty/loading/error/validation behavior. Create/edit and filtered views share a contract where the task is the same. Inline pickers, confirmations, filters, payment entry and sheet variants are specified with their owning screen and in the component library, not counted again as pages.

| Family | IDs | Surfaces |
|---|---|---|
| Access | A01–A06 | Welcome, sign in, register, verify, request reset, reset password |
| Setup | B01–B03 | Business identity, regional defaults, first location and review |
| Shell | G01–G03 | All destinations / More, local changes, unavailable destination |
| Overview | H01 | Business overview and period disclosure |
| Catalog | P01–P04 | Products & services, item detail, item editor, categories |
| Locations | W01–W03 | Warehouses, warehouse detail, warehouse editor |
| Stock | I01–I07 | Stock overview, item at location, movement entry, transfer, history, movement detail, discrepancies |
| Recipes | R01–R05 | Recipes, formula detail & capacity, editor, record batch, consumption history |
| Counterparties | C01–C03 | Customer/supplier directory, detail, editor |
| Sales | S01–S04 | Sales history, sale editor, invoice detail, sales return |
| Purchases | U01–U04 | Purchase history, purchase editor, bill detail, purchase return |
| Expenses | E01–E04 | Expense history, expense editor, detail, expense categories |
| Reports | F01–F07 | Library, sales, purchases, expenses, profit & loss, product profitability, trends & comparisons |
| Inbox | N01–N02 | Notification center, alert detail |
| Guidance | K01–K02 | Sample recommendations, evidence & suggested action |
| Settings | T01–T10 | Settings hub, profile, business, region, appearance, notifications, account, team, member editor, role matrix |

## Information architecture

**Entry gates:** Welcome → sign in or register → verify when required → finish business setup → workspace. A returning local session resumes the workspace; a half-finished setup resumes its last valid step. See A01–B03 for the explicit demo boundary.

| Shell level | Destinations and children |
|---|---|
| Pinned | Overview H01 |
| Operations | Sales S01 (Customers C01); Purchases U01 (Suppliers C01); Expenses E01 (Categories E04). Returns and payment entry start from the original document, not a global Create menu. |
| Catalog & stock | Products & services P01 (Categories P04); Inventory I01 (Warehouses W01, History I05, Discrepancies I07); Recipes R01 if enabled (Consumption R05) |
| Insights | Reports F01; Recommendations K01 |
| Utilities | Bell → Notifications N01; local-save status → Local changes G02; Settings T01 → personal, business and team settings |

**Native navigation contract**

- These IDs are stable destinations, not server paths. Detail destinations take stable record IDs, not list indices. A scoped link also carries business context and, where relevant, warehouse, lot, period, or source document. Recheck eligibility on arrival.
- The stack is workspace → section → record → task. A registered deep link enters the same shell and synthesizes its parent list when there is no history. Hold the intended destination through sign-in/setup; resolve it only in an eligible workspace. Unknown, missing, disabled and restricted destinations use G03, without exposing hidden record information.
- List selection, query, filters, sort, loaded page and scroll anchor survive drill-down and Back. Cross-links remember their source: Back from an alert's stock item returns to the alert. A just-created record replaces its editor in history. Picker quick-add returns a selection to the existing draft rather than stacking another editor on Back.
- Windows uses clickable ancestors and Back; Android uses Up and system/predictive Back. Dismiss the topmost overlay first; a dirty editor gets the same exit choice on either platform. Tab switches keep each root's stack; switching away from an unsaved task first runs its exit guard. Reselecting the active tab returns to its root after the same guard. At a root, Android Back returns to Overview and then yields to the system. Sign-out clears authenticated navigation history.
- No desktop-style tab bar of every feature on a phone. No inactive buttons for unavailable integrations. Hide actions outside the role's scope; explain a restriction on a direct link. Disable an otherwise permitted action only with a visible reason (for example, no stock to return).

### Role-aware presentation (demo policy for review)

| Role | What the UI prioritizes | Scope limits | Android compact tabs (leading → trailing) |
|---|---|---|---|
| Owner | Entire business, configuration and team | Cannot remove/demote the last active owner | Overview · Sales · Stock · More |
| Manager | All operational records, returns, reports, alerts and recommendations | Read business settings and team roles; no ownership, team or regional-business changes | Overview · Sales · Stock · More |
| Accountant | Read sales, purchases, stock and costs; record payments, manage expenses, review reports | No stock movements, catalog changes, returns, team administration or new sales/bills | Overview · Sales · Stock · More |
| Inventory Manager | Manage catalog, warehouses, movements, recipes; see purchase lines needed to receive; read supplier details | No sales, bill posting, payment entry, expense or profit reports. Purchase receipt view shows what/where/how many, not financial summaries. | Overview · Stock · Products · More |
| Salesperson | Create sales, select/manage customers, read sellable catalog and availability; view own sales | No purchase costs, margins, returns, stock editing, other staff's invoices or financial reports | Overview · Sales · Products · More |

All roles have personal settings and a scoped inbox. Overview, search results, links, breakdowns, and recommendations inherit the same scope, including hidden amounts in accessibility labels. Settings distinguishes personal preferences from owner-only workspace changes. This table is a **presentation policy**, not authorization; the eventual backend must enforce its own decisions. If a role changes mid-task, keep non-sensitive context, recheck access and never post using old permissions.

## Responsive layouts

Sizes below are **logical pixels**, measured in the safe window, not device model, browser width or physical pixels. `W` is window width; `C` is usable content width **after** navigation and page padding. A wide window does not guarantee a wide table. Text scaling or an open hinge may require the narrower composition sooner.

| Safe width W | Windows composition | Android composition |
|---|---|---|
| Under 600 | Narrow-window mode: labeled Menu button opens the sidebar as a drawer. One content column, record summaries, full-page editors. Keep shortcuts and visible Back. | Four labeled bottom destinations; top app bar with title and contextual action. More opens G01. One column, full-page details/editors; filters and short pickers in sheets. |
| 600–839 | 72-wide rail plus an expandable overlay menu; do not steal width by pinning an open drawer. One primary work surface. | Navigation rail replaces bottom tabs. A single wider list or form, centered; sheets for short choices, full pages for editing. |
| 840–1199 | 72 rail by default; can pin a 224 sidebar if at least 640 content pixels remain; otherwise expand as overlay. Toolbar, ledger or record summaries according to C. | Rail, persistent list only if both panes meet their minimums. Landscape phones with short usable height keep full-page tasks. Never require a mouse. |
| 1200 and up | 224 sidebar by default; remember collapse to 72. Content centered to max 1440 (dashboard 1280). Quiet top context bar, optional detail/summary pane. | Large tablet: expandable rail and touch-sized controls; use independent panes, not a stretched phone column. Keep native Back, pickers and safe insets. |

- **Windows anatomy:** business identity at sidebar head; selected destination marked by shape, weight and accent; collapsible groups; settings and local state in footer. A collapsed item has a label on focus/hover and an accessible name. Page header = ancestor/title on the leading side, period or context and **one** primary action on the trailing side. In a rail, the full list is one labeled menu away.
- **Android anatomy:** put business context in Overview/More; keep other titles short. Details and full-screen forms replace root chrome and show Up; hide bottom navigation during focused entry. Put the final action above the safe inset/IME in a scroll-safe footer; at short heights let it join the scroll. Keep the invalid field and its error visible when the keyboard opens.
- **Lists:** at C ≥ 760 use the feature's core table columns; at C ≥ 1024 reveal supporting columns. Drop supporting columns before changing to summary rows. Below 760 use identity + amount/quantity + status + one secondary line. The rest belongs on detail. Never force a phone to pan across a transaction table.
- **Dual pane:** require C ≥ 1000 and room for a ≥ 400 list and ≥ 480 detail with a 24 gap; otherwise navigate to a full page. Resizing preserves selected ID, focus where possible, filters and draft. RTL swaps pane order, not the selected record. Separate foldable panes across a hinge only if both fit.
- **Forms:** single reading column, max 640. Only tightly related pairs (quantity/unit, rate/amount) share a row when each has ≥ 200. With C ≥ 1000 a 280–320 review rail may sit beside a form. On a phone the review is inline immediately before Save; multi-line entry uses repeatable item summaries, not an editable grid.
- **Insets and scale:** 16 outer margin compact, 24 medium, 32 expanded; 16/24 section gutters. No hard height on translated text or record rows. At 200% text, wrap actions into a labeled menu, stack metric pairs and use summary rows even on a larger device. No clipped prices or hidden submit actions.

## Review gate

The next decision is approval or revision of the designs, particularly receipt timing, recipe posting mode, role scope and the one-currency reporting rule. The [acceptance chapter](acceptance.md) defines how those decisions will be tested. **No implementation or SDK installation is part of this specification.**
