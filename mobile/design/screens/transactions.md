# Screen atlas · Sales, purchases, expenses & contacts

[Review index](../README.md) · W = Windows; A = Android. [Money, period, local-write and stock rules](../interaction-rules.md) apply. “Record” means save a business event on this device, not charge a card, send an invoice, pay a supplier or contact a bank.

## Sales

### S01 · Sales history & overview — find a sale or start one
- **Layout:** W period header with net sales and posted sale count, document ledger (ref/date, customer, amount, payment status, returns); separate Drafts filter. A period chip, compact summary, chronological rows with customer, reference, total and paid state. Salesperson scope says “My sales”.
- **Actions/navigation:** **New sale** → S02; row → S03 or resume S02 for a draft; search ref/customer, filter dates, status and returns, sort, page; Customers → C01. Clear filters restores only the current sales list.
- **States:** Empty = record first sale or read-only explanation; no matches = change range/clear filters; loading = totals and records independently; error = retain cached page, Retry, do not hide old drafts. **Checks:** valid dates and permitted ownership scope; drafts/void-like test fixtures never counted as revenue.

### S02 · Sale editor — record goods/services and payment in one pass
- **Layout:** W customer picker (Walk-in initially), posting date, warehouse when required, searchable line editor and a review rail with subtotal/discount/tax/total, received amount, method, due and stock effect. A full page with Add item, repeatable line summaries, one-line task editor, inline totals and bottom Record sale. Discounts, tax, lot choice and notes are progressive disclosures; show a nonzero adjustment even when collapsed.
- **Actions/navigation:** **Record sale** → S03 with invoice reference, local status and links to stock/payment effects. Secondary: select/add customer C03, find item by name/SKU/barcode text, change eligible lot, remove line with undo, Save draft/Cancel. Preserve draft when returning from a picker. No hardware barcode scanner is assumed.
- **States:** Empty = no lines yet, focus Add item; no sellable catalog → P03 if permitted or ask a catalog manager. Loading = resolve price/availability, then save once; error = identify the exact insufficient/expired line or missing material, show available vs required, keep payment and draft. Failed save creates neither revenue nor stock changes.
- **Checks:** ≥ 1 active sellable line, quantity > 0 in unit steps, price ≥ 0, valid line discount/tax and non-future date. Reconcile displayed total and paid amount; require method for amount received and named customer if money remains due. Physical lines need location/eligible lots and combined availability across **all** lines; services skip stock; at-sale recipe lines consume proportionate eligible ingredients instead of finished stock. Explain consumption before posting. No service-only sale blocked for lack of warehouse.

### S03 · Sale / invoice detail — understand what was sold, paid and returned
- **Layout:** W invoice header/ref/date, customer snapshot, line/discount/tax breakdown, original total, linked return credits, net collectible, payments, outstanding or credit balance, local/stock history. A summary amount + payment state, expandable lines then payments/returns/activity. Identify an invoice preview as local, not sent.
- **Actions/navigation:** **Record payment** if amount due and role permits; otherwise primary is View lines. Payment sheet: amount (default remaining), method, date, optional note; Save appends a payment and stays here. Secondary Return items → S04, open linked I06 or return evidence within this detail, view customer C02. New sale is available after completion. Back returns to originating list/alert/report.
- **States:** Empty payments/returns = “No payments/returns recorded”; loading = read posted snapshot, independently load history; error = Retry history without erasing invoice; missing record → G03. **Checks:** positive payment ≤ current due, date from sale through today, method required; no further payment on settled/credit sale. Respect permission (Owner/Manager/Accountant can add later payments; Salesperson can record initial payment on own sale). Posted lines are immutable.

### S04 · Sales return — credit only eligible original lines
- **Layout:** W original invoice and table of sold / already returned / return now, return reason, per-line disposition (return to sellable stock / do not restock), credit, any refund being recorded and net due preview. A select line → quantity/disposition → inline credit and confirmation. Link original lot/location evidence; do not present a blank negative sale.
- **Actions/navigation:** **Record sales return** → S03 focused on new return ref, line quantities, credit/refund and movement if any. Secondary select partial quantities, review original, Save draft/Cancel. A credit reduces the amount due; a locally recorded refund is a separate money event, not an automatic payout.
- **States:** Empty = nothing eligible left, go to original invoice; loading = original line snapshots + prior returns; error = another return changed eligibility, show new limit and keep valid lines. Local failure posts neither credit nor stock.
- **Checks:** Owner/Manager; original posted source, ≥ 1 positive quantity within each remaining line, reason and date between source date and today; eligible location/lot for sellable restock. Services have no restock; at-sale ingredients are **not** reconstructed by a food return. Unusable/expired items cannot become sellable. Refund ≤ actual refundable overpayment after this credit, method required if nonzero. Use original prorated tax/discount rounding.

## Purchases

### U01 · Purchase history & overview — track supplier bills and receipts
- **Layout:** W header with net purchases and outstanding receipts, ledger: bill ref, supplier, bill date, value, **payment** and **receipt** status in separate columns. A bill rows with supplier, total, two explicit state labels; chips for To receive / Unpaid / Drafts. Receipt-only role sees receivable quantities and references, not bill totals or money filters.
- **Actions/navigation:** **New purchase** → U02 (receipt-only primary = Review to receive); row → U03; Suppliers → C01 supplier scope; search ref/supplier, filters, paging, resume draft. Opening from an I02 shortage can carry item/warehouse into a new bill, never auto-post it.
- **States:** Empty = no supplier bills yet; no matches → clear filters; loading = scoped figures/list; error = Retry affected section, retain receipt scope. **Checks:** valid dates/role; do not equate a paid bill with received goods or count drafts as purchases.

### U02 · Purchase editor — record a bill and choose receipt timing
- **Layout:** W supplier/date/optional supplier reference, item lines with purchase price, qty, discounts and tax; summary rail shows bill value, paid, due and a distinct receipt choice. A stacked supplier and lines, “Receive goods now / Receive later”, then financial and stock-impact review. Default **Receive later**; service-only bills display “No stock receipt”.
- **Actions/navigation:** **Record purchase** → U03. For Receive now, final label “Record purchase & receive”; show exact receiving warehouse, lots/expiries and quantities. Secondary quick-add supplier C03/item P03, edit payment/method, Save draft/Cancel. For mixed/partial delivery record the bill and use the partial receipt path at U03 → I03.
- **States:** Empty = choose supplier and Add item; missing supplier/catalog → eligible quick-add; loading = lookup existing supplier refs/prices or post; error = conflicting supplier ref/archived line/invalid lot or write failure, preserve draft, no partial bill/receipt.
- **Checks:** supplier required; active lines, positive representable quantities, nonnegative price and valid discount/tax, date not future; supplier's external bill ref unique per supplier when provided. Paid ≤ total, method if paid. Receive now requires physical lines, eligible warehouse/lot data for each and explicit expired-lot acknowledgement. At-sale virtual output cannot be received as finished stock. Receive later must not create a movement.

### U03 · Bill detail — see what was ordered, received, paid or credited
- **Layout:** W bill facts + side-by-side financial and fulfillment sections; line rows billed / received / unreceived canceled / remaining to receive, with original and net amounts, receipts, payments and returns. A “Payment” and “Delivery” blocks with separate labels, then lines and history. Receipt-only variant omits financial values and payment actions entirely.
- **Actions/navigation:** **Receive remaining** → linked I03 if there are outstanding physical quantities and user may receive; otherwise Record payment when due/permitted or View lines. Secondary Purchase return → U04; payment sheet amount/method/date/note; open supplier C02, receipt I06 or credit detail within bill. Return from I03 refreshes remaining lines, keeping context.
- **States:** Empty = no receipts yet with Receive remaining, or Not applicable for services; no payment yet is explicit. Loading = load snapshot plus linked events; error = Retry affected section; missing → G03. **Checks:** current remaining quantities on entry and at commit; payments > 0 and ≤ outstanding, date from bill through today, method required. A returned received good does not reopen its original receipt entitlement.

### U04 · Purchase return / supplier credit — correct a posted bill
- **Layout:** W original bill, eligible lines and original amounts, two clearly named outcomes: “Return received goods” (stock leaves a location) or “Credit unreceived goods/service” (no stock movement). Show quantity, prior credits, reason, credit and any supplier refund recorded. A one-line-at-a-time selection and signed before/after summary.
- **Actions/navigation:** **Record purchase return** → U03 at new credit/evidence; inspect original receipt/lot I06, change eligible quantities, Save draft/Cancel. No supplier message, shipping or banking action is implied.
- **States:** Empty = no creditable quantity remains, return to U03; loading = receipts, prior credits and available quantities; error = stock already sold/changed or line already credited; show remaining, reselect, preserve draft. No partial removal on write failure.
- **Checks:** Owner/Manager; positive qty within uncredited source. Physical return ≤ net received and actual returnable stock at selected location/lot; unreceived credit ≤ outstanding and reduces future receivable qty; service credit never touches stock. Date from bill through today, reason, original line valuation; any recorded refund must fit actual supplier credit balance and have a method.

## Expenses

### E01 · Expense history — identify operating costs
- **Layout:** W period total, search and ledger of date, category, description/payee, amount and method; active/void/draft filters. A grouped-by-date rows with category, amount and description; filter sheet for category, method and date. Avoid showing purchase bills as expenses.
- **Actions/navigation:** **Record expense** → E02; row → E03 or resume draft; Manage categories → E04; Expense report → F04 with range; page/sort/clear filters.
- **States:** Empty = “No expenses recorded”, create if allowed; filtered empty = widen period; loading = summary/list separately; error = Retry retained page. **Checks:** valid range, totals exclude drafts/voids; distinguish local save state from method.

### E02 · Expense editor — record or correct a simple outlay
- **Layout:** W compact form: amount/currency, category, paid-by method, business date, optional payee and description; one summary line. A amount first, native numeric keyboard and date/category pickers, review before sticky Save. Editing an existing expense shows prior value and reason for change.
- **Actions/navigation:** **Save expense / Save correction** → E03; add category via E04 short editor, Save draft, Cancel. Use a normal expense, not a supplier bill, for operating costs such as utilities.
- **States:** Empty = blank amount and explicit today default; no categories → choose system Other or add category. Loading = options/current revision/saving; error = retain data, indicate invalid category or changed revision, Retry after review. **Checks:** amount > 0 with currency precision, active category, payment method and non-future date; description required for Other, correction reason for an edit. No stock effect. A correction revises the expense once with a visible history, not a second expense.

### E03 · Expense detail — verify classification and corrections
- **Layout:** W amount, category, method, date, note, created/changed history and local status; A expense heading, amount, labeled facts then history (including original and corrected values). Voided record stays readable with reason.
- **Actions/navigation:** **Edit expense** → E02 if active; View report → scoped F04; Void in overflow → confirmation naming amount and requiring reason; on success stay on E03 labeled Voided, no reported cost. Read-only primary = View category report.
- **States:** Empty optional payee/note = “Not provided”; no edits = original event only. Loading = snapshot/history; error = Retry or missing → G03. **Checks:** only eligible active expense can be edited/voided; check current revision; no hard deletion of posted expenses or duplicate void.

### E04 · Expense categories — maintain report groupings
- **Layout:** W list of category, active status and usage count with short name editor; A list + add/edit sheet. Different namespace from product categories. System Other remains available.
- **Actions/navigation:** **Add category**; rename; open filtered E01; archive used category (historical category snapshot retained), restore, or delete unused after confirmation. From E02 return selected category to the form.
- **States:** Empty custom groups = show Other and Add; loading = read counts/save; error = Retry, keep prior group and current draft name. **Checks:** trimmed unique name, no delete of referenced category, no removal of Other. Archived category not selectable on new entries.

## Customers & suppliers

### C01 · Counterparty directory — find the right person or business
- **Layout:** W titled Customers **or** Suppliers, search name/contact, ledger of name, reference/contact and permitted recent activity; A name/contact rows with explicit customer/supplier scope. Reuse component and schema, not an ambiguous mixed picker.
- **Actions/navigation:** **Add customer/supplier** → C03; row → C02 in directory mode; in S02/U02 picker mode primary is Select and return ID. Filter active/archived, show more; Back restores calling scope.
- **States:** Empty = add first eligible party (sales also offers Walk-in); no matches = Clear search or quick-add; loading = read matching scope; error = Retry page without losing draft. **Checks:** correct contact type and role, archived contacts excluded from new documents.

### C02 · Counterparty detail — see relationship and related records
- **Layout:** W name, contact info, active state, linked permitted sales or purchases and balance if eligible; A facts then recent document rows. Show “Not provided” for missing phone/email; no fictitious address map or message action.
- **Actions/navigation:** **New sale / New purchase** with party preselected when permitted; otherwise View associated permitted records. Edit → C03, open S03/U03, archive/restore or delete unused contact via named confirmation. Posted counterparty snapshots remain readable.
- **States:** Empty = “No linked transactions”; loading = profile first then related records; error = retry region, unavailable party → G03. **Checks:** do not expose another salesperson's invoice or unrestricted supplier balances; block archive if unsettled/draft references require it; never delete used contacts.

### C03 · Counterparty editor — add just enough information to transact
- **Layout:** W short labeled form: party type fixed by caller, display name required, optional phone/email/note; A full-page compact form or large-text-safe sheet. Warn of similar names with contact disambiguation instead of forbidding real people with the same name.
- **Actions/navigation:** **Save customer/supplier** → C02 or return selection to the exact caller draft; secondary choose an existing match or Cancel. No invitation, email or contact upload.
- **States:** Empty = blank new fields, prefill explicit search text as name only; loading = check similar records/read revision/save; error = preserve input, Retry; missing edit target → G03. **Checks:** valid name, plausible optional email, optional phone treated as text (leading +/zeros allowed); no arbitrary country-only format; valid type and permission.
