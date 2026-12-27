# Screen atlas · Catalog, warehouses, stock & recipes

[Review index](../README.md) · W = Windows; A = Android. All editors use the [shared validation, draft and local-save contract](../interaction-rules.md). “Available” is sellable stock **at a named location**, not the sum of every location. Read-only roles see details without edit affordances or hidden price data.

## Products & services

### P01 · Catalog — find a sellable item
- **Layout:** W searchable ledger: name/type, SKU, category, selling price, availability/status; optional location/cost columns only with room and permission. A product rows: optional thumbnail, name, selling price, type and availability; filter sheet for type, category, status and location. Services show “Service”, not “0 stock”.
- **Actions/navigation:** **Add item** → P03; select row → P02; manage categories → P04; search name/SKU/barcode, sort, filter, load next page, resume drafts. When called as a picker return the chosen eligible ID rather than navigating to detail.
- **States:** Empty = “Add your first product or service”; no matches = Clear filters; loading = ledger/list placeholders or retained page; error = Retry read/page, preserve query. **Checks:** ignore invalid/deleted filter IDs with notice; archived items excluded from new transaction pickers but remain searchable in history.

### P02 · Item detail — inspect economics and availability
- **Layout:** W identity, image/status and labeled facts, selling/purchase price and indicative margin, units, per-warehouse stock rows, recent movements and recipe link if applicable; A identity then grouped facts with expandable Stock/Activity. For services replace stock with service unit and recent sales. For at-sale recipes show capacity rather than finished stock.
- **Actions/navigation:** **Edit item** → P03; location → I02, recipe → R02; secondary Archive/Restore or Delete via named confirmation. Unused, unreferenced item with zero stock may be deleted; referenced item offers Archive instead. Return to P01 at original position; archived detail remains linkable.
- **States:** Empty optional fields = “Not set”; no movements = “No stock recorded” + permitted receive action; loading = read item then related panels; error = retry failed panel, missing item → G03. **Checks:** omit margin for unknown cost/zero price; recheck references, dependent active formulas, open drafts and stock before archive/delete. Resolve nonzero stock/active dependencies first; never orphan history.

### P03 · Item editor — create/edit a physical product or service
- **Layout:** W max-width form: Identity (type, name, category, SKU, optional barcode/image); Pricing (purchase/unit cost if known, selling price, read-only margin); Unit and status. Stock options only for physical items (unit precision, lot/expiry tracking). A same sections stacked, optional details collapsed, live price review above Save. Show current stock read-only; change stock via I03, not an editable catalog count.
- **Actions/navigation:** **Save item** → P02; from quick-add, return populated line to caller. Add category → P04 short editor and return selected category; replace/remove image; Cancel/Save draft. On new stock item offer “Record opening stock” → I03 with item selected, not a mandatory second modal.
- **States:** Empty = choose type, blank name and prices, explicit unit; loading = category/options and existing revision, saving; error = retain edits, show duplicate identifier/image/file/storage issue at its field; Retry. **Checks:** name, valid category if used, unit, supported quantity step, nonnegative selling price (explicit zero allowed), optional nonnegative cost. SKU/barcode unique per workspace when provided; preserve zeros. Image must decode as JPEG/PNG, ≤ 5 MiB. Warn before clearing stock-only fields on switch to service; block changing type/unit semantics after dependent stock, recipes, drafts or posted lines exist.

### P04 · Catalog categories — organize without losing items
- **Layout:** W two-column list of category name and item count, inline task dialog for name; A grouped rows/count, short add/edit sheet. “Uncategorized” is a system fallback, not a deletable category.
- **Actions/navigation:** **Add category**; rename; select count → filtered P01. Delete unused category with confirmation. For a used category choose a replacement or Uncategorized, preview affected count, confirm reassignment/removal together. Return to picker with new category selected if invoked from P03.
- **States:** Empty = default Uncategorized and Add category; loading = counts/options or saving one change; error = keep previous assignment, Retry in editor. **Checks:** unique trimmed category name, replacement exists and differs from source; system fallback cannot be renamed/deleted.

## Warehouses

### W01 · Warehouse directory — manage stock locations
- **Layout:** W name, location note, active/default status and count of stocked lines; A location rows with status labels. Reachable from Inventory and Business settings; no global context switch silently changing a draft's warehouse.
- **Actions/navigation:** **Add warehouse** → W03; open W02; filter active/archived; after onboarding, “Set up stock tracking” → owner setup in T03. Read-only users see why setup is needed.
- **States:** Empty = first-location prompt or tracking-disabled explanation; loading = local locations; error = Retry without resetting selected location. **Checks:** respect workspace scope and tracking flag; do not aggregate heterogeneous quantities into a warehouse total.

### W02 · Warehouse detail — see a location and act in context
- **Layout:** W identity/default label, low/expiring line counts, stock ledger scoped to warehouse and recent movements; A location header with Stock and Activity sections. A count is labeled as item lines or lots, not currency.
- **Actions/navigation:** **View stock** → scoped I01; Receive → I03; Transfer → I04 with source; Edit → W03; make default or archive/restore with confirmation. Back to directory, or originating stock record.
- **States:** Empty = “No stock at this location”, receive first stock; loading = header then stock/activity; error = per-section Retry, absent location → G03. **Checks:** archive only an empty warehouse with no outstanding receipts/drafts/dependencies; choose another active default first if needed. Preserve its name in posted movements.

### W03 · Warehouse editor — add or update location identity
- **Layout:** W compact form, name, optional location/description, “Use as default for new stock tasks”; A full-page or short task sheet with identical labeled controls. Default never rewrites existing documents.
- **Actions/navigation:** **Save warehouse** → W02, or return selected ID to originating picker; Cancel discards only after dirty check. Stock quantities are not set here.
- **States:** Empty = no selected location/name; loading = load existing snapshot/save; error = conflict or local failure, retain fields. **Checks:** trimmed unique name (including archived entries, offer Restore), notes limit, at least one active default when tracking and locations exist.

## Inventory

### I01 · Inventory overview — identify what needs attention
- **Layout:** W prominent All warehouses/location selector, dated stock summary (low-stock lines, expiring/expired lots), search, status chips and item/location ledger with available, unit, threshold and nearest expiry. A selector and count links above actionable rows: name, location, available vs threshold and status. No total of “pieces + kg”.
- **Actions/navigation:** **Receive stock** → I03; row → I02 (ask for location if viewing an aggregate); filters for low/expiring/expired/item/location; History I05, Discrepancies I07, Warehouses W01, Transfer I04. Scope persists on return.
- **States:** Empty = no warehouse → W01, no physical items → P03, no movements → Receive; no warnings is a neutral filtered state. Loading = status/counts independent from ledger; error = Retry affected read, never report “all healthy” on failure. **Checks:** only permitted locations, no services; show “Not monitored” for unset threshold and date of stock snapshot.

### I02 · Item at location — explain quantity and stock risk
- **Layout:** W item + warehouse heading, on-hand vs sellable vs threshold, lot rows (quantity, expiry, state), movement excerpt with before/after. A stacked quantity summary, lot disclosure and chronological events. Anchor a highlighted lot when opened from an expiry alert.
- **Actions/navigation:** **Record movement** → I03, with Receive/Issue/Count choice; Transfer → I04; see item P02/history I05. “Set low-stock threshold” opens a small quantity editor, Clear means stop monitoring at this location. For at-sale output use R02 capacity and ingredient links instead of a finished-stock receipt.
- **States:** Empty = legitimate item/location with no movements, zero on-hand + Receive; not tracked = explain, no fabricated lot table. Loading = snapshot/lot reads; error = preserve location, Retry; missing → G03. **Checks:** threshold ≥ 0 in item unit/precision, unset distinct from zero; re-read before applying; only Inventory Manager, Owner and Manager can edit stock policy.

### I03 · Record stock movement — receive, issue, count or fulfill a bill
- **Layout:** W operation selector, source/reference, item, warehouse, lot/expiry if tracked, positive quantity (or actual count), date/reason, before → after review. A full-page task with read-only context chips, numeric keyboard and signed-impact review. From U03, show only remaining receivable lines with original unit, billed/received/remaining and destination; allow partial receipt. An optional standalone incoming cost is labeled as valuation, not a bill.
- **Actions/navigation:** **Receive / Issue / Save count adjustment** as appropriate → I06 or back to U03 with receipt link. Secondary: choose an outstanding bill instead of standalone receipt, select lines/lots, Save draft, Cancel. Opening-stock receipt has explicit reason. Stock-only receipt states “No purchase or payment will be recorded”.
- **States:** Empty = select active physical item and warehouse, link to catalog/location setup if absent; no receivable lines → return to bill, “Already received”. Loading = current balances/remaining lines, posting; error = changed count or line already received, show new remaining amount and keep draft for review; write failure → Retry without partial movement.
- **Checks:** source/item/location, unit precision, date not future, reason (linked bill is the reason for a receipt), required lot and expiry for tracked item. Issue ≤ eligible balance (explicit write-off can select expired lot); counted quantity ≥ 0 and variance ≠ 0. For bill receipt each positive amount ≤ outstanding; exclude service lines. Review expired-lot warning; never receive twice on repeated submit.

### I04 · Transfer stock — move goods between locations
- **Layout:** W source and destination selectors separated by a directional arrow and explicit “From/To” labels, item/lot, qty, date, reason and paired balances; A stacked From, To, lot/quantity, two before/after rows and review. No monetary inflow/outflow.
- **Actions/navigation:** **Confirm transfer** → I06 showing both legs under one reference; swap locations only before entry or after confirming reset of incompatible lot; add destination W03 if permitted; Save draft/Cancel.
- **States:** Empty = fewer than two active locations, explain and offer W03; no stock at source = choose another item/location. Loading = read both balances; error = changed balance or destination archived; hold draft, reselect/review. Failed local save posts neither leg.
- **Checks:** distinct active locations, stocked item/lot at source, positive representable quantity ≤ source balance, date not future and reason. Preserve lot, expiry and non-sellable state at destination, never make expired stock sellable by moving it.

### I05 · Movement history — trace what changed and why
- **Layout:** W period, warehouse, item, reason/type filters; ledger of time, item, signed quantity/unit, from/to or location, reason/source and reference. A dated timeline with quantity, location pair and reason; no bare unexplained “−5”.
- **Actions/navigation:** **Inspect movement** → I06; filter/search reference, open source doc, load older page. Return preserves range and filters. Transfers have one grouped event with two inspectable legs, not two unrelated transactions.
- **States:** Empty = no movements yet (Receive if permitted); no matches = clear filter or widen range; loading = skeleton/append indicator; error = retain rows, Retry failed page. **Checks:** valid date pair, permitted location/reference; distinguish archival/missing source from a read failure.

### I06 · Movement detail — read the audit trail
- **Layout:** W reference/time, reason, author label, item, locations, lot/unit, signed change and before/after table; source/related movement links. A summary sentence (“Received 8 kg at Main”), then facts; two explicit legs for transfer; lines grouped for production/receipt.
- **Actions/navigation:** **Open source** → sale, bill, batch/recipe, count or return evidence as applicable; standalone event's primary is View stock → I02. Secondary: view full item history. No editing/deleting a posted movement; a real count correction starts a new I03 with reason.
- **States:** Empty optional source = “Standalone receipt/adjustment”, not an empty link; loading = read immutable snapshot; error = Retry or missing → G03. **Checks:** read-only; confirm permission on linked source (stock-only roles need not see financial amounts).

### I07 · Discrepancies — reconcile physical count with recorded stock
- **Layout:** W location and date filters, count-adjustment ledger: item/lot, expected at count, actual, variance/unit, date, reason; A rows with “Expected / Counted / Difference” and reference. Report only recorded count differences, not invented shrinkage estimates.
- **Actions/navigation:** **Record count** → I03 Count; row → I06; filter location/date/item and sign, clear filters. Opening from a warehouse preserves that scope.
- **States:** Empty = “No count differences recorded in this period” (not proof stock was counted); loading = report snapshot; error = Retry, keep prior range. **Checks:** valid date range; never combine unrelated units; recorded expected quantity is the historical snapshot, not today's balance.

## Recipes & material use (optional capability)

### R01 · Recipe library — find formulas and capacity
- **Layout:** W warehouse selector and list of output, yield, active mode/version, producible output or limiting input; A output rows with “Makes …”, mode and capacity at the selected location. Explain “Define what one batch uses”.
- **Actions/navigation:** **Create recipe** → R03; row → R02; Consumption history → R05; switch location/search; resume draft. If disabled, navigation is hidden; an eligible direct link explains enablement at T03.
- **States:** Empty = teach with “4 portions use 1 pack”, then Create; no location/items → W03/P03 first; loading = definitions then availability; error = formulas remain readable if capacity read fails; retry that part. **Checks:** distinguish no formula, inactive formula and zero capacity; respect feature flag/role.

### R02 · Recipe detail & capacity — see formula and limiting material
- **Layout:** W output/yield/mode/version, formula in plain language, table of material, per-batch requirement, available now and remaining after a proposed batch/quantity; capacity summary names limiting item at chosen warehouse. A stacked “To make [yield]…” rows + location picker, expandable calculation and consumption history.
- **Actions/navigation:** **Record batch** → R04 for build-to-stock; for at-sale mode **Review materials** → I02 for limiting ingredient (or first ingredient if tied). Secondary Edit → R03, simulate quantity without save, history R05, archive formula with confirmation if no open dependent drafts. A previous posted version remains inspectable.
- **States:** Empty availability = “Stock not available for calculation”, zero known = “Not enough [material]”; loading = version then quantities; error = retry capacity while retaining formula; missing → G03. **Checks:** preview a positive representable quantity, stock is not reserved. No Record batch in at-sale mode.

### R03 · Recipe editor — express consumption without formulas to type
- **Layout:** W sentence builder “For [4] [portions] of [output], use…” then repeatable input rows (raw item, amount, fixed unit), one explicit posting mode with explanation; optional notes/version preview. A output & yield first, add one ingredient at a time via picker, then preview in words and choose when stock changes. No code or algebra input.
- **Actions/navigation:** **Save recipe / Save new version** → R02; add/change/remove ingredient (undo before save), add missing catalog item via P03, Cancel/Save draft. Show before/after quantities on edit; saving changes future operations only, no material consumed.
- **States:** Empty = no eligible output/raw items → P03; new recipe starts without sample ingredients; loading = read catalogs/current version; error = conflicting active version, invalid archived ingredient or save failure; keep draft and show repair target.
- **Checks:** active physical output, positive yield and at least one active stockable raw input; positive compatible quantities/units, no duplicate ingredient, self-reference, cyclic dependency or at-sale virtual ingredient. One active formula per output. No mode switch with finished stock or unresolved dependent drafts; explain how to resolve. Unit precision must support the intended portioning.

### R04 · Record production batch — turn materials into finished stock
- **Layout:** W selected formula version, warehouse, positive whole number of standard batches, output lot/expiry if tracked, ingredient lots and per-line required/available/after review; A full-page review with material exceptions expanded. Explicit sentence “Consumes … and adds …”.
- **Actions/navigation:** **Record batch** posts linked input issues and output receipt together → I06 grouped batch; secondary adjust count/location, inspect material I02, Save draft/Cancel. R05 links back to this evidence; completed batch is not an editable form.
- **States:** Empty = no build-mode active formula/warehouse, link R01/W01; no capacity = show limiting quantity and review stock. Loading = current capacity then commit; error = stock/version changed, re-review all effects; failed save changes neither inputs nor output.
- **Checks:** build-to-stock mode only; whole batches ≥ 1 within current capacity, eligible unexpired input lots, representable quantities, active location, output lot/expiry when required, non-future posting date. Completed unit cost only when input costs known.

### R05 · Consumption history — see actual material use
- **Layout:** W filters for date, location, formula/material and source (Batch / At sale), ledger of reference/version, output quantity and input usage; A timeline with output, input quantity/unit and linked source. No implication that a saved formula itself consumed stock.
- **Actions/navigation:** **Inspect consumption** → grouped I06 with actual inputs and version; secondary view R02 historical version or originating S03 if permitted; page/filter. Back restores filters.
- **States:** Empty = “No batches or recipe-linked sales recorded here”; link to eligible R02 or change dates; loading = local movement history; error = Retry without recomputing historic usage from new formulas. **Checks:** range/location valid, aggregate only matching units/materials, use posted consumption snapshots.
