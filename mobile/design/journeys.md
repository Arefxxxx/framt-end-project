# Ten critical user journeys

[Review index](README.md) · These diagrams describe the **proposed** navigation and observable result. Brackets are choices; arrows are UI transitions, not network calls. In all write journeys the final progress state ends only after a durable local save. On failure the person stays with their input; on Back from a successful detail they do not re-enter a posted form.

## J01 · First-time registration and business setup

```
A01 Welcome → A03 Register → A04 Verify demo code
                                ├─ incorrect/expired → retry/new demo code
                                └─ valid → B01 Business → B02 Region → B03 Review
                                            ↑      Edit from review       │
                                            └────────────────────────────┘
B03 [track stock now + first location | configure later] → H01 empty workspace
```

1. The owner can choose فارسی before typing. Choose Create demo account; the form names the mock boundary and asks for name, email and matching demo passwords. Inline errors retain non-secret input. No mail-delivery claim.
2. Paste the visible local demo code; valid verification opens business setup. An expired code offers a new local challenge. Existing verified session with incomplete setup resumes the last saved non-secret step, not the password screen.
3. Choose a business name/type, then currency, timezone, language and reporting defaults. Review a real formatted amount/date and first day of week. Type suggests options but never forces recipes.
4. Stock business: configure first warehouse and optionally recipes. Service business: skip location and recipes, with no warehouse validation. Review/edit a previous step without losing later fields. **Open workspace** commits setup once.
5. **Success:** H01 shows the named workspace, empty financial state and a permitted first action. “Open sample workspace” is a different, explicitly labeled path, not silent seeding. **Recovery:** failed final write leaves B03 intact; leaving setup saves only non-secret progress. Desktop has a step index; Android has “Step n of 3” and scroll-safe Next.

## J02 · Create a product (or a service)

```
P01 Catalog → P03 New item → [Physical product | Service]
                    ├─ new category → P04 editor → same P03 draft
                    └─ Save → P02 detail → [optional I03 opening stock] → I06
```

1. Catalog → Add item. Name “Filter cartridge”, SKU `FC-01`, unit piece (whole), price GBP 10, optional unit cost GBP 6 and image. Price review shows indicative margin 40%; it is not a historical report.
2. Choose or create a category. Show barcode/lot settings only when relevant. An image-picker cancel leaves the previous image unchanged. A service substitutes a service unit and has no stock subsection.
3. **Save item** checks identifier uniqueness, name, unit, unit step and money precision. Duplicate SKU highlights the field; archived match can be inspected instead of duplicating it. Save draft/cancel never changes posted catalog or stock.
4. **Success:** P02 exposes the searchable new item; stock initially zero/not yet recorded. Opening stock is a separate I03 event with reason, unit cost if known, and location. From a sale's quick-add picker, Save returns the selected item to the original line, not the catalog home. Windows keeps related price fields together; Android stacks them and puts review above Save.

## J03 · Receive inventory against a purchase

```
U03 Bill (8 ordered, 0 received) → I03 Receive remaining → choose Main + 5
                                     ├─ invalid lot/qty → correct line
                                     └─ receive → U03: 5 received / 3 remaining
                                                         └─ linked receipt → I06 evidence
I01 → I03 standalone receipt → I06 (stock only; no bill/payment)
```

1. Receiving clerk opens a bill with outstanding physical lines; receipt-only role sees items/quantities, not margin or payment. “Receive remaining” carries bill ID, line IDs, units and earlier receipts.
2. Choose location, actual delivered qty 5 (of 8) and required lot/expiry. Review the location balance before/after and the still-open qty 3. An expired lot needs explicit acknowledgement and stays non-sellable.
3. **Receive** re-reads remaining/stock. If a different saved receipt already took two units, display the new ceiling; never silently cap a number. A repeated tap on progress does not duplicate the movement.
4. **Success:** return to U03 with linked I06 evidence and “Part received”; I05 shows item, +5, location, time and bill reason. Receiving the last 3 sets Received. Payment and purchase totals do not change. **Recovery:** failed local write posts nothing, keeps lines and enables Retry. W permits inline partial quantities; A opens each line and shows the combined receipt review before posting.

## J04 · Create a sale

```
H01 New sale / S01 → S02 → customer + lines → [stock | at-sale materials | service]
                   → discount/tax → payment + review → Record sale → S03 invoice
                                                           └─ stock effects → I06
```

1. Start with a walk-in sale or select/create a customer. Search by name/SKU and enter quantity. Only ask for warehouse/lots on lines that affect stock. Quantity controls keep the unit visible.
2. Example: 4 cartridges × GBP 10, one GBP 4 line discount, 10% tax → GBP 36 net + 3.60 tax = **39.60**. Enter received 20 and method; show 19.60 still due and require a named customer. Fully paid walk-in needs no customer record.
3. Check eligibility of all lines together. A made-to-order line lists material usage instead of deducting finished goods; services skip stock. Insufficient stock or an expired lot takes focus to that line with actual available quantity; no revenue is posted yet.
4. **Record sale** produces one immutable S03 invoice, local payment evidence and exactly the applicable stock events. The financial band uses 36, not amount paid or tax-inclusive total. Back returns to the invoker; Record payment or Return items starts a new linked task, not an edit of the invoice.
5. **Recovery:** Save draft & leave resumes the same lines, not a sale; local failure preserves payment input. W supports tabbing through line fields and a fixed review rail; A edits one line on a full-height task and reviews totals above the keyboard-safe footer.

## J05 · Record a purchase

```
U01 → U02 Supplier + bill lines + payment
                   ├─ Receive later → U03 Not received → I03 partial/full receipt
                   ├─ Receive now + location/lot → U03 Received + I06 event
                   └─ Service only → U03 Receipt not applicable
```

1. Choose a supplier (quick-add C03 returns to the draft), bill date and optional supplier reference. Add purchased lines at purchase price, not selling price. Enter discounts/tax where applicable.
2. Example: 8 cartridges × GBP 6 = bill value 48. Set Unpaid by entering paid 0; payment method not required. Review bill value separately from receipt state. **Receive later** is default; partial deliveries use the linked receipt path.
3. If goods are present now, explicitly choose Receive now. Enter eligible location/lot information for all physical lines and preview the exact stock addition. If only part arrived, record bill now then receive just that quantity.
4. **Success:** U03 shows both payment and receipt status. Unreceived bill changes net purchases by 48 and stock by zero; received-now bill changes purchases once and stock once. It is not an operating expense. **Recovery:** duplicate supplier reference or invalid receiving location stays on U02; no bill-without-its-promised-receipt on failed combined write. Desktop comparison rail and Android stacked review label both effects independently.

## J06 · Register an expense

```
H01 action menu / E01 → E02 amount + category + method + date → Save → E03
                           └─ add category → E04 → same E02       └─ F04 category report
```

1. Accountant enters GBP 7, Utilities, Cash, business date and an optional description. Date defaults to business today, not a device day in another timezone. Other category requires a meaningful description.
2. Format money on blur after parsing localized digits. Missing method, invalid date or excessive decimal precision is an inline error, never coerced to a zero-value expense.
3. **Success:** E03 shows a local reference, date, amount, category, method and history. E01 and F04 show one operating expense, no stock movement. Edit with a reason corrects that record and keeps a revision trail; Void confirms and removes it from totals while preserving evidence.
4. **Recovery:** failed save retains input and category; cancel/save-draft has no report effect. On Android the amount and category precede optional fields; Windows lets Enter select a category but not accidentally post the whole expense.

## J07 · Define a recipe and see consumption

```
T03 enable recipes (if needed) → R01 → R03 Output + yield + materials + mode
                                             → Save version → R02 capacity
  Build to stock: R02 → R04 Record batch → I06 inputs out + output in → R05
  Use at sale:    S02 Record sale        → I06 inputs out only         → R05
```

1. Choose a physical final item “Pasta portion”; set yield to 4 portions. Add 1 pack of pasta (unit permits quarter packs). Preview sentence: **“For 4 portions, use 1 pack.”** Ingredient stock remains visible per chosen location, not bundled across warehouses.
2. Select the mode using consequences, not jargon: “Prepare in advance — use ingredients when I record a batch” or “Prepare on sale — use ingredients when I record a sale.” Cannot reference self, a cyclic dependency, a service or an incompatible unit. Saving creates a version, **not** a stock event.
3. At 2 packs available, R02 shows 2 complete batches / 8 portions and limiting material pasta. In at-sale mode a sale of 4 portions uses 1 pack and leaves 1; no −4 finished-stock movement. In build mode recording 1 batch uses 1 pack and adds 4 finished portions; a later sale of 4 takes those 4 portions **without consuming another pack**.
4. **Success:** R05 links actual versioned quantities and source sale/batch; a formula edit does not rewrite it. **Recovery:** stale capacity, whole-unit mismatch, or missing input prevents posting and identifies the material. W previews required/remaining columns; A progressively adds materials and explains the formula in words before Save.

## J08 · Investigate a low-stock alert

```
H01 Needs attention / N01 → N02 “Main: 2 pieces available; threshold 3”
     → I02 exact item + Main → I05 why it fell
                             ├─ goods arrived → I03 receive (or U03 linked receipt)
                             ├─ stock elsewhere → I04 transfer
                             └─ not yet delivered → U02 bill, Receive later
     → I02 current balance → Back to N02 (historical alert + current condition)
```

1. Open an alert, marking it read only after detail loads. Inspect date and affected warehouse. Compare snapshot with current condition: stock at another location is not relief at Main.
2. Look at movement history to understand the drop. Choose a truthful next action: review a bill, transfer actual available units, or receive actual delivered stock. Creating a bill alone cannot resolve the shortage. View-only role can inspect but not modify stock.
3. **Success:** if a movement brings Main above 3, the active warning clears on refreshed overview, N02 remains as history labeled no longer active. Marking read or editing an unrelated warehouse never resolves it. If already resolved before opening, skip remedial CTA.
4. **Recovery:** current-stock read fails → show timestamped snapshot and Retry, no assumed balance. Desktop can keep the scoped list in its pane; Android Back retraces item → alert → inbox at prior scroll position.

## J09 · Review financial performance

```
H01 period → financial band → Financial breakdown → F05 Profit & loss
            ├─ revenue driver → F02 → S03 source lines
            ├─ expense driver → F04 → E03 source
            └─ compare periods → F07 → Plot / Values → source range
```

1. Owner selects This month or a custom range. Resolve dates in workspace reporting calendar/timezone and display them in personal language. Invalid end before start leaves prior selection unchanged. Current-stock warnings keep their as-of-now label.
2. Review net sales and profit, disclose purchases, cost of sales and expenses. In the sale example net sales 36, attributable cost 24 and expense 7 mean net profit **5**; the GBP 48 purchase bill is not deducted again. If cost is unknown, show “Cost data incomplete” with affected lines instead of 29 or an invented margin.
3. Open a driver, compare earlier dates and inspect contributing invoice/expense. A zero baseline yields no percent. Chart values are reachable by touch, keyboard or a values list, not only hover. Scope survives every drill-down and Back.
4. **Success:** the owner can explain a reported figure down to recorded events and see the basis (before tax, after returns). **Recovery:** stale/failed report region is labeled with Retry, no false zero. W shows comparison columns; A stacks current/previous values per line, with comparison details by disclosure.

## J10 · Use a recommendation without delegating a business decision

```
H01 one sample suggestion / K01 → K02 why + evidence + date + possible benefit
            ├─ inspect source → I02 / F02–F04 / U03 / R05 → Back
            ├─ permitted next step → prefilled task → review → optional local save
            └─ dismiss → K01 Dismissed → restore
```

1. Owner opens “Review replenishment for Filter cartridge”, labeled **Sample recommendation**, priority High. Read location, available quantity, sales period, source records and conditional benefit (“May avoid a stockout”), not a promised saving.
2. Compare evidence with current facts. If stock has arrived, show evidence date and “Stock has changed”; offer View stock or Dismiss, not a prefilled excess order. Missing evidence or lack of permission removes the write action, with an explanation.
3. If still relevant, open a prefilled purchase draft for the correct item/location. If there is no confirmed purchase yet, leave it as a draft. To post a real purchase record the owner must select supplier, confirm price/quantity and decide receipt timing. No purchase occurs on opening, dismissing, or following a suggestion. Cancel returns to K02 unchanged.
4. **Success:** any saved bill is an ordinary U03 record with local evidence; dismissed sample suggestions can be restored. No “AI achieved savings” counter. **Recovery:** failed source lookup keeps explanation and Retry; failed dismiss restores the prior state. W can compare evidence and action side by side; A places the action after evidence in reading order.
