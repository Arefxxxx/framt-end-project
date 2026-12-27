# Visual system & component contracts

[Review index](README.md) · Proposed tokens for native Flutter themes, in logical pixels unless noted. The organizing surface is a **ledger**: calm leading labels, aligned figures, thin separators, and a visible next action. Use one outlined region for related information, not a shadowed card per value. Reserve saturated color for action, focus and meaning.

## 1 · Color roles

Use roles, not feature-specific color constants. Values are opaque sRGB unless an alpha is stated. Light is the initial theme; Settings offers Light, Dark and System. Check the actual rendered state pairs during implementation.

| Token / use | Light | Dark |
|---|---|---|
| Canvas / app background | `#F7F8FA` | `#101318` |
| Surface / fields and content | `#FFFFFF` | `#181C23` |
| Surface subtle / sidebar, sticky header | `#F2F4F7` | `#20252E` |
| Surface hover / neutral row | `#EAEFF4` | `#2A303A` |
| Text primary / figures | `#17212E` | `#F0F3F7` |
| Text secondary / labels | `#475467` | `#C3CBD6` |
| Text muted / metadata, hints | `#59677A` | `#A5B0BE` |
| Divider / decorative boundary only | `#DDE2E9` | `#343D49` |
| Input edge / necessary control boundary | `#788597` | `#8996A7` |
| Brand / primary fill, links, selected text | `#234EB5` | `#A9C4FF` |
| Brand hovered / pressed | `#1D429B` / `#17367F` | `#BCD1FF` / `#93B5FF` |
| On brand or strong destructive fill | `#FFFFFF` | `#101820` |
| Brand subtle / selected row, info tint | `#EAF0FF` | `#202E49` |
| Focus ring | `#2457CD` | `#B4D0FF` |
| Success ink / tint | `#126244` / `#E6F4EC` | `#84DAB0` / `#193329` |
| Warning ink / tint | `#854600` / `#FFF2DE` | `#F4BD76` / `#382B1A` |
| Critical ink / tint | `#AA2838` / `#FCECEF` | `#FFA3AC` / `#3D232B` |
| Info ink / tint | `#244F9E` / `#EAF0FF` | `#ACC7FF` / `#202E49` |
| Disabled ink / fill | `#5D697A` / `#EEF0F3` | `#9099A6` / `#262B33` |
| Modal scrim | `#101828` at 36% | `#000000` at 56% |

**Pairing:** semantic ink on its tint or on the base surface. Strong destructive confirmation uses critical ink as fill with on-fill text. Neutral secondary actions use primary text on surface. Selected state uses tint + leading marker/check + label, not tint alone. Draw a 2-pixel focus ring with a 2-pixel surface-colored separation so it works on filled and unfilled controls. Borders used only as dividers are not focus indicators. No red/green-only deltas: say “Profit down 8%” or “4 kg below threshold”. An increase in expenses is not a green success by default.

For reference, the flat light brand/white pair is 7.42:1, muted text on the light sidebar is 5.23:1, and the light input edge on the canvas is 3.53:1. These token calculations are not a substitute for measuring the eventual rendered controls. Do not apply a second opacity reduction to already-muted text.

**Copy and status:** use sentence case, action + object, and named quantities. Neutral = “Saved on this device” (ذخیره‌شده در این دستگاه); warning = “Low stock” (موجودی کم); critical = “Expired” (منقضی‌شده); sample evidence = “Sample recommendation” (پیشنهاد نمونه). Payment, fulfillment and sync never share an ambiguous label like “Done”. Localize whole sentences with quantity placeholders and plural rules, not concatenated English word fragments; have native speakers review terminology before release.

## 2 · Typography & numbers

Bundle the **full Vazirmatn family with Persian and Latin coverage** and its distribution license when implementing, pinned to an inspected release. Prefer one variable font asset (weights 400–700) to different metrics on each platform. English and Persian use the same family; no network font loading. Verify Persian joining, marks, Latin identifiers, bold faces, both digit sets and minus signs from actual bundled assets before sign-off. No forced uppercase, letter spacing on Persian, or artificially condensed amounts.

| Role | Size / line height | Weight | Use |
|---|---|---|---|
| Hero figure | 36 / 48; compact 30 / 42 | 600 | One leading amount, not every metric |
| Page title | 28 / 40; compact 24 / 36 | 600 | One per page |
| Section | 20 / 32 | 600 | A ledger, form group or report section |
| Subheading / secondary metric | 17 / 28 | 600 | Total, record name, key result |
| Body | 15 / 24 | 400 | Descriptions, forms, mobile records |
| Table / compact body | 14 / 22 | 400 | Cell text, inline detail |
| Label / action | 14 / 22 | 600 | Field label, button, section navigation |
| Metadata | 13 / 20 | 400 | Date, status explanation, comparison basis |
| Caption | 12 / 20 | 500 | Axis ticks and supplemental captions only |

Use tabular lining numerals where the chosen font supports them; verify with varying amounts. Right-align numeric table cells **within their column** in both scripts, mirror column order in RTL, and keep currency and signs directionally isolated. Narrate a value with unit/currency and sign; never pronounce a trend just as “up arrow”. An identifier that truncates in a list is available in full on detail; never truncate the significant digits of a balance. Heights above are preferred line heights, not clipping boxes. Respect platform text scaling, bold text and reduced motion.

## 3 · Geometry, elevation and motion

| Token | Values and application |
|---|---|
| Spacing scale | 4 icon/label micro-gap; 8 related metadata; 12 field internals; 16 row/field spacing; 24 component groups; 32 page sections; 48 major separation. Use 2 only for outlines and optical alignment. |
| Radius | 4 compact tags; 8 fields/buttons/menu rows; 12 grouped surfaces/dialogs; 16 top corners on mobile sheets. Full round only for avatars, dots or a switch track. |
| Rules | 1-pixel dividers/control edges; 2-pixel focus/active indicators. Align shared edges to the layout grid. |
| Elevation 0 | No shadow: pages, form groups, metric band, lists and sidebar. |
| Elevation 1 | Floating menus: offset (0, 2), blur 8, spread 0, `#101828` at 12% light / black at 28% dark, plus divider edge. |
| Elevation 2 | Dialog/sheet: (0, 8), blur 24, spread 0, `#101828` at 16% light / black at 36% dark + modal scrim. Never nest elevated cards. |
| Motion | 120 ms state fade; up to 180 ms pane/sheet transition. No count-up money, looping shimmer, bouncing charts or layout jumps. Under reduced motion use immediate state changes; keep textual progress. |
| Icons | One bundled Material outlined family, 20 desktop / 24 touch, filled only for selected navigation if needed. Leading icon expresses object or action, not decoration. Mirror Back, Next and drill-in arrows in RTL; do not mirror currency signs, clocks or product images. |

## 4 · Shared component library

**Common states:** resting → hover (pointer only) → keyboard focus → pressed → busy/success or inline error. Disabled is not busy. Name icon-only controls; tooltip on focus/hover, visible text for consequential actions. Minimum pointer control height 36; touch hit area at least 48 × 48 including clear, stepper, bell and row actions. Adjacent hit areas must not overlap. Allow wrapping rather than shrinking labels.

### Actions and chrome

| Component | Anatomy and behavior |
|---|---|
| PrimaryButton | One filled verb per task region (“Record sale”, “Receive 8 units”). Leading icon optional. Preserve its width on save; progress + “Saving…”; ignore repeated taps. Never use “OK” for a consequential write. |
| SecondaryButton / TextAction | Outlined neutral for an alternate task; text for Cancel, Back, View all. Text links have an underline or explicit disclosure affordance. Put rare actions in a labeled overflow, not a row of icons. |
| DestructiveAction | Neutral menu item opens confirmation; final destructive button uses critical styling and names the object/action. Offer Archive instead of Delete when history exists. Do not make danger the initially focused control. |
| IconAction | Visible focus, accessible name and state/count (“Notifications, 2 unread”); phone toolbar retains at most two utilities before overflow. Close/Back have distinct labels. |
| AppSidebar / NavRail / BottomDestinations | Stable selection, labels and scoped destinations from the [navigation contract](README.md). Persist desktop collapse preference. The selected item is announced; icons alone are never the only way to discover a destination. |
| PageHeader / AppTopBar | One heading and context line; leading Back/ancestors when nested. Trailing primary action and period/context as space allows. On compact widths move secondary actions into overflow or below heading. |
| StatusBadge | Small icon + noun (“Part-paid”, “Low stock”, “Sample”) on semantic or neutral tint. Non-interactive unless visibly a filter button. Financial, fulfillment and local-save states are **separate** badges/lines. |

### Entry and selection

| Component | Contract |
|---|---|
| AppTextField | Persistent label above value, optional marker where needed, hint/example, helper or error below. 40–44 visual height desktop; ≥48 touch. Required error after interaction or submit, not on first paint. Paste works. Enter submits only a single-purpose short form; in multiline text it inserts a newline. |
| MoneyField / QuantityField | Amount and adjacent fixed currency/unit; descriptive accessible label; decimal keyboard on Android; normalize both digit sets. Preserve in-progress separator/sign, format on blur. A non-numeric value is never silently zero. See [precision rules](interaction-rules.md). |
| SearchField | Labeled query and Clear. Apply local search after a short pause (target 200 ms); Enter applies now; clearing restores prior scope. Keep caret/focus while results update. Match localized names and normalized SKU/identifiers. |
| EntityPicker | Search, identity + disambiguator (SKU, unit, location or contact type), selected check. Desktop anchored menu for short choices, searchable dialog for many; Android short sheet or full-screen searchable picker. Return selected ID; Cancel preserves previous value. Authorized quick-add returns to the same draft line. |
| Select / Switch / ChoiceGroup | Label, current value, helper describing consequence. Binary settings use a switch with a textual state; exclusive options have a checked radio. Do not use disabled switches for read-only facts. |
| Date / PeriodPicker | Today, This week, This month, Last month, Custom. Show the exact inclusive dates and business timezone. Custom offers start/end fields **and** accessible calendar navigation in the active display calendar; Apply commits both, Cancel commits neither. Reopen with current selection. |
| ImageField | Optional local image, preview, Replace, Remove. Native file chooser on Windows, system image picker on Android; no broad library permission for one image. Cancel keeps old image; explain size/type/decode failure and offer another file. Neutral initials fallback. |
| LineItemEditor | Product, unit, quantity, price, total; discount/tax under Details. Desktop repeatable rows; Android tappable line summaries opening one line editor at a time. Add line returns focus to the new picker. Remove is undoable before save. Errors identify the specific line. |
| FilterPanel | Active count and removable chips. Apply replaces filters atomically; Clear all affects this list only; dismiss leaves applied filters intact. Desktop popover/side panel; Android sheet with Reset and Apply above inset. Never clear a query because a page was opened. |

### Information, feedback and overlays

| Component | Contract |
|---|---|
| LedgerTable | Sticky labeled header, 40 high; rows min 48, header/subtotal rules, no zebra stripes by default. Identity pinned visually to leading edge; totals aligned with amount column. Sort indicator + announced direction; stable tie-break by ID. Row opens detail by click/Enter; overflow does not also open row. Keep full value/details accessible. |
| ResponsiveDataList / ProductTile | Desktop ledger ↔ compact list without losing record selection. Mobile row min 68: title + amount/stock on first line, identifier/date and status below; optional small thumbnail for catalog only. Tap opens detail; no swipe-only actions. Start with 25 items, desktop page controls with range; mobile explicit “Load 25 more” with remaining count when known. Preserve anchor on append/failure. |
| MetricBand / FinancialMetric | Label, value and currency, basis, comparison period; optional disclosure for drivers. Thin dividers rather than cards. Use “No comparison” for zero/absent baseline; do not render infinite growth. Distinguish cost missing from zero. |
| TrendFigure | One measured series by default, labeled axes/unit/interval and selected point. Comparison is labeled/dashed where supported. Keyboard arrows/tap select bucket, visible “View values” lists identical numbers and dates. Gaps in missing data, not fabricated zeros; no tooltip-only facts. |
| NotificationItem / RecommendationItem | Severity or priority word + icon, title, scoped record/location, evidence date, one next action. Unread uses weight + textual semantics. Recommendations always carry “Sample recommendation” in the mock source. |
| EmptyState / FilteredEmpty | Name the missing object and a permitted next action; distinguish “No expenses yet” from “No expenses match”. Use text, not oversized illustrations. No create button if the role cannot create. |
| LoadingState / ErrorState | Reserve space for first read; short progress label for assistive tech. Cached content remains readable on refresh. Inline recoverable error has Retry and what is preserved. Whole-page error only if nothing safe to show. Failed append retries that page, not the entire list. |
| Feedback / LocalStatus | Announced, nonblocking saved message plus a durable detail/status entry. Do not rely on a transient snackbar for a failure. A banner explains unavailable data or local persistence failure and gives a real recovery path. No fake sync spinner. |
| ConfirmationDialog | Title verb + object; concise effect, count/value if relevant, Cancel + explicit action. Desktop max 440; phone dialog or full-height sheet at large text. Focus starts on safe action, traps within modal, restores to invoker. Dirty-form three-way choice follows [draft rules](interaction-rules.md). |
| TaskSheet / Dialog | Short settings or selection only. Desktop anchored overlay if enough room; Android modal sheet with title, close, scroll area and safe footer. Escape, Back and scrim dismiss a clean overlay. Dirty sheet intercepts dismiss; promote to full-page for multi-line entry, IME or large text. A drag handle is not a required interaction. |

**Keyboard & semantics:** logical focus order is header → query/filters → results → contextual actions. Tab/Shift+Tab traverse; arrow keys within a choice group or picker; Enter opens selected record; Space toggles a switch; Esc closes the top overlay; Alt+Left navigates back on Windows. Ctrl+F targets the current list's search when present. Never install a letter shortcut inside a text field. Announce title on navigation, filtered result count after Apply, errors on submit, and success once. Focus first invalid field and scroll its label/error into view. Test with Narrator, TalkBack, touch, hardware keyboard, RTL and enlarged text, not just pointer screenshots.
