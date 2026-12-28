import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../core/format.dart';
import '../../domain/business.dart';
import '../../shared/forms.dart';
import '../../shared/desktop.dart';
import '../../shared/layout.dart';
import '../../shared/ledger.dart';
import '../../shared/period.dart';
import '../transactions/details.dart';
import 'warehouses.dart';
import '../../shared/task_draft.dart';

class InventoryPage extends StatefulWidget {
  final String? initialSite;
  const InventoryPage({super.key, this.initialSite});
  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  late String site = widget.initialSite ?? '';
  String state = 'all';
  final ledger = GlobalKey();
  @override
  Widget build(BuildContext c) {
    final b = c.book, now = c.desk.now;
    final can = b.actor.role.allows(Ability.stock);
    final alerts = b.stockSignals(now);
    final rows = <LedgerRow>[];
    final balances = b.balances();
    for (final s in b.sites.where((s) => site == '' || s == site)) {
      for (final p in b.items.where(
        (p) => p.active && p.physical && b.recipeFor(p.id)?.atSale != true,
      )) {
        final flags = alerts.where((x) => x.item == p.id && x.site == s);
        if (state != 'all' && !flags.any((f) => f.type == state)) continue;
        final n = b.available(p.id, s, now);
        final key = Uri(pathSegments: [p.id, s]).toString();
        final dates = balances
            .where((r) =>
                r.item == p.id && r.site == s && r.qty > 0 && r.expiry != null)
            .map((r) => r.expiry!)
            .toList()
          ..sort();
        rows.add(
          LedgerRow(
            id: key,
            supporting: dates.isEmpty ? '—' : c.date(dates.first, short: true),
            title: p.name,
            meta: p.sku,
            extra: b.siteLabel(s),
            status: flags.isEmpty
                ? p.threshold(s) == null
                    ? c.t('Not monitored', 'بدون حد هشدار')
                    : c.t('No stock alert', 'بدون هشدار')
                : flags.any((x) => x.type == 'expired')
                    ? signalType(c, 'expired')
                    : signalType(c, flags.first.type),
            tone: flags.isEmpty ? 0 : 3,
            value: '${c.qty(n)} ${p.unit}',
            order: n,
            icon: Icons.layers_outlined,
            open: () => openPage(c, StockDetail(p.id, s)),
          ),
        );
      }
    }
    final desktop = DesktopLayout.windows(c);
    Widget list(bool bounded) => LedgerList(
        key: ledger,
        bounded: bounded,
        view: (site, state),
        rows: rows,
        label: c.t('Stock item', 'قلم موجودی'),
        contextLabel: c.t('Warehouse', 'انبار'),
        supportLabel: c.t('Nearest expiry', 'نزدیک‌ترین انقضا'),
        statusLabel: c.t('Stock status', 'وضعیت موجودی'),
        valueLabel: c.t('Available', 'قابل استفاده'),
        inspectorLabel: c.t('Item at location', 'موجودی قلم در انبار'),
        inspector: (id) {
          final pos = Uri.parse(id).pathSegments;
          return StockDetail(pos.first, pos.last, embedded: true);
        },
        empty: c.t(
            'No physical items in this view.', 'کالایی با این شرایط نیست.'));
    return WorkPage(
      workbench: desktop ? list : null,
      title: c.t('Inventory', 'موجودی انبار'),
      eyebrow: c.t('CATALOG / STOCK', 'فهرست / موجودی'),
      description: c.t(
        'Sellable quantities, by location. Expired lots are excluded.',
        'مقدار قابل فروش هر انبار، بدون سری‌های منقضی.',
      ),
      actions: [
        OutlinedButton(
          onPressed: () => openPage(c, const Warehouses()),
          child: Text(c.t('Warehouses', 'انبارها')),
        ),
        if (can)
          addAction(
            c.t('Receive stock', 'دریافت کالا'),
            () => openStockTask(c, site: site.isEmpty ? null : site),
          ),
      ],
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            OutlinedButton.icon(
              onPressed: () async {
                final s = await choose(c, c.t('Location', 'انبار'), {
                  '': c.t('All warehouses', 'همهٔ انبارها'),
                  ...b.siteOptions,
                });
                if (s != null) setState(() => site = s);
              },
              icon: const Icon(Icons.warehouse_outlined, size: 18),
              label: Text(
                site.isEmpty ? c.t('All warehouses', 'همهٔ انبارها') : b.siteLabel(site),
              ),
            ),
            for (final v in ['all', 'low', 'expiring', 'expired'])
              ChoiceChip(
                label: Text(
                  v == 'all'
                      ? c.t('All stock', 'همه')
                      : '${signalType(c, v)} · ${digits('${alerts.where((a) => a.type == v && (site == '' || a.site == site)).length}', c.fa)}',
                ),
                selected: state == v,
                onSelected: (_) => setState(() => state = v),
              ),
            TextButton(
              onPressed: () => openPage(c, MovementHistory(site: site)),
              child: Text(c.t('Movement history', 'گردش انبار')),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (!desktop) list(false),
      ],
    );
  }
}

String signalType(BuildContext c, String t) => switch (t) {
      'low' => c.t('Low stock', 'موجودی کم'),
      'expired' => c.t('Expired', 'منقضی'),
      _ => c.t('Expiring soon', 'نزدیک انقضا'),
    };

class StockDetail extends StatelessWidget {
  final String product, site;
  final bool embedded;
  const StockDetail(this.product, this.site,
      {super.key, this.embedded = false});
  @override
  Widget build(BuildContext c) {
    final b = c.book, p = b.items.where((i) => i.id == product).firstOrNull;
    if (p == null ||
        !b.stock ||
        !b.sites.contains(site) ||
        !p.physical ||
        (b.actor.role == Role.sales && (!p.active || !p.sellable)))
      return Detail(
          c.t('Inventory', 'موجودی'),
          Empty(
              c.t('Stock record unavailable', 'سابقهٔ موجودی در دسترس نیست'),
              c.t('Return to the permitted inventory or catalog view.',
                  'به بخش مجاز موجودی یا فهرست کالا بازگردید.')));
    final lots = b.balances().where((r) => r.item == product && r.site == site);
    final can = b.actor.role.allows(Ability.stock),
        qty = b.available(product, site, c.desk.now);
    final body = WorkPage(
      eyebrow: '${p.sku} / ${b.siteLabel(site)}',
      title: p.name,
      actions: [
        if (can)
          addAction(
            c.t('Record movement', 'ثبت گردش'),
            () => openStockTask(c,product:product,site:site),
          ),
      ],
      children: [
        Surface(
          child: Facts({
            c.t('Warehouse', 'انبار'): b.siteLabel(site),
            c.t('On hand', 'موجودی فیزیکی'):
                '${c.qty(sum(lots.map((r) => r.qty)))} ${p.unit}',
            c.t('Available now', 'قابل فروش'): '${c.qty(qty)} ${p.unit}',
            c.t('Low-stock threshold', 'حد هشدار'): p.threshold(site) == null
                ? c.t('Not monitored', 'پایش نمی‌شود')
                : c.qty(p.threshold(site)!),
          }),
        ),
        if (can)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () async {
                final v = await askText(
                  c,
                  c.t(
                    'Minimum quantity · enter “off” to unmonitor',
                    'حداقل موجودی · برای لغو «off» بنویسید',
                  ),
                );
                if (v == null || !c.mounted) return;
                await runLocal(
                  c,
                  () => c.desk.edit(Ability.stock, (b) {
                    final n = fixedInputForStock(v);
                    require(
                      n != null || v == 'off',
                      'Enter a quantity.',
                      'یک مقدار وارد کنید.',
                    );
                    b.setThreshold(product, site, n);
                  }),
                );
              },
              child: Text(c.t('Edit threshold', 'تغییر حد هشدار')),
            ),
          ),
        if (p.tracked) ...[
          const SizedBox(height: 16),
          SectionHead(c.t('Lots & expiry', 'سری ساخت و انقضا')),
          Surface(
            child: Column(
              children: [
                for (final r in lots)
                  ListTile(
                    title: Text(r.lot),
                    subtitle: Text(
                      r.expiry == null ? '—' : c.date(r.expiry!),
                    ),
                    trailing: Text('${c.qty(r.qty)} ${p.unit}'),
                  ),
                if (lots.isEmpty)
                  Text(
                    c.t('No lots received.', 'سری ساختی دریافت نشده است.'),
                  ),
              ],
            ),
          ),
        ],
        if (b.actor.role != Role.sales) ...[
          const SizedBox(height: 16),
          SectionHead(c.t('History at this location', 'گردش در این انبار')),
          const SizedBox(height: 8),
          MovementList(product: product, site: site),
        ],
      ],
    );
    return embedded ? body : Detail(b.siteLabel(site), body);
  }
}

int? fixedInputForStock(String input) => fixedInput(input, 3);

class MovementHistory extends StatelessWidget {
  final String site;
  final Period? initial;
  const MovementHistory({super.key, this.site = '', this.initial});
  @override
  Widget build(BuildContext c) => Detail(
        c.t('Inventory', 'موجودی'),
        WorkPage(
          title: c.t('Stock movements', 'گردش کالا'),
          eyebrow: c.t('STOCK / HISTORY', 'موجودی / سوابق'),
          children: [MovementList(site: site, initial: initial)],
        ),
      );
}

class MovementList extends StatefulWidget {
  final String? product;
  final String site;
  final Period? initial;
  const MovementList({super.key, this.product, this.site = '', this.initial});
  @override
  State<MovementList> createState() => _MovementListState();
}

class _MovementListState extends State<MovementList> {
  bool counts = false;
  late Period? period = widget.initial;
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (period != null)
                PeriodButton(period!, (p) => setState(() => period = p)),
              TextButton.icon(
                  onPressed: () => setState(() => period =
                      period == null ? monthPeriod(b, c.desk.now) : null),
                  icon: const Icon(Icons.date_range_outlined, size: 17),
                  label: Text(period == null
                      ? c.t('Filter dates', 'فیلتر تاریخ')
                      : c.t('All dates', 'همهٔ تاریخ‌ها'))),
              FilterChip(
                label:
                    Text(c.t('Count discrepancies only', 'فقط اختلاف شمارش')),
                selected: counts,
                onSelected: (v) => setState(() => counts = v),
              ),
            ]),
        const SizedBox(height: 8),
        LedgerList(
          contextLabel: c.t('Location', 'انبار'),
          statusLabel: c.t('Event', 'رویداد'),
          supportLabel: c.t('Source / reason', 'منبع / دلیل'),
          label: c.t('Movement', 'گردش'),
          valueLabel: c.t('Change', 'تغییر'),
          empty: c.t(
            'Posted stock movements will appear here.',
            'گردش‌های ثبت‌شده اینجا نمایش داده می‌شوند.',
          ),
          rows: [
            for (final m in b.moves.reversed.where(
              (m) =>
                  (widget.product == null || m.item == widget.product) &&
                  (widget.site == '' || m.site == widget.site) &&
                  (!counts || m.flow == StockFlow.count) &&
                  (period == null || period!.has(m.date)),
            ))
              LedgerRow(
                date: m.date,
                dateLabel: c.date(m.date, short: true),
                reference: m.ref,
                supporting: m.reason,
                title: b.item(m.item).name,
                meta: '${m.ref} · ${c.date(m.date, short: true)}',
                extra: m.postedSite,
                status: c.flowName(m.flow),
                value:
                    '${m.qty > 0 ? '+' : ''}${c.qty(m.qty)} ${b.item(m.item).unit}',
                order: m.qty,
                icon: m.qty > 0 ? Icons.south_west : Icons.north_east,
                open: () => openPage(c, MovementDetail(m.ref)),
              ),
          ],
        ),
      ],
    );
  }
}

class MovementDetail extends StatelessWidget {
  final String ref;
  const MovementDetail(this.ref, {super.key});
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final ms = b.moves.where((m) => m.ref == ref).toList();
    final links = {
      for (final r
          in b.rows('links').where((r) => ms.any((m) => m.id == r['move'])))
        r['doc'] as String
    };
    final sources = [
      for (final k in DocKind.values)
        ...b.visibleDocs(k).where((d) =>
            d.id == ref ||
            links.contains(d.id) ||
            d.credits.any((r) => r['id'] == ref))
    ];
    return Detail(
      c.t('Movement detail', 'جزئیات گردش'),
      WorkPage(
        title: ref,
        eyebrow: c.t('POSTED / STOCK RECORD', 'ثبت‌شده / گردش کالا'),
        actions: [
          for (final d in sources)
            OutlinedButton.icon(
                onPressed: () => openPage(c, DocDetails(d.id)),
                icon: const Icon(Icons.receipt_long_outlined, size: 17),
                label: Text('${c.docName(d.kind)} · ${d.id}'))
        ],
        children: [
          for (final m in ms) ...[
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionHead(
                    c.book.item(m.item).name,
                    note: c.flowName(m.flow),
                  ),
                  Facts({
                    c.t('Location', 'انبار'): m.postedSite,
                    c.t('Quantity change', 'تغییر موجودی'):
                        '${c.qty(m.qty)} ${c.book.item(m.item).unit}',
                    c.t('Before → after', 'قبل ← بعد'):
                        '${c.qty(m.j['before'])} → ${c.qty(m.j['after'])}',
                    c.t('Date', 'تاریخ'): c.date(m.date),
                    c.t('Recorded by', 'ثبت‌کننده'): m.actor,
                    if (m.lot != '') c.t('Lot', 'سری ساخت'): m.lot,
                    c.t('Reason / source', 'دلیل / منبع'):
                        m.reason.isEmpty ? m.ref : m.reason,
                  }),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

Future<void> openStockTask(BuildContext c, {String? site, String? product, String mode = 'receive'}) async {
  final ref = await openDraftTask(c, 'movement', Ability.stock, (draft) =>
      StockEditor(site:site, product:product, initialMode:mode, saved:draft));
  if (ref is String && c.mounted) await openPage(c, MovementDetail(ref));
}

class StockEditor extends StatefulWidget {
  final String? product, site;
  final String initialMode;
  final Json? saved;
  const StockEditor({super.key, this.product, this.site, this.initialMode = 'receive', this.saved});
  @override
  State<StockEditor> createState() => _StockEditorState();
}
class _StockEditorState extends State<StockEditor> with Inputs<StockEditor> {
  late String mode, product, site, to, lot, supplier, postKey;
  String? result;
  DateTime? expiry;
  bool init=false, expiredOk=false;
  int? expected;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if(init) return;
    init=true;
    final b=context.book, j=widget.saved;
    product=j?['product'] ?? widget.product ?? b.items.where((p)=>p.active && p.physical && b.recipeFor(p.id)?.atSale!=true).firstOrNull?.id ?? '';
    site=j?['site'] ?? widget.site ?? b.sites.firstOrNull ?? '';
    mode=j?['mode'] ?? widget.initialMode; to=j?['to'] ?? ''; lot=j?['lot'] ?? '';
    supplier=j?['partyId'] ?? ''; postKey=j?['operation'] ?? operation;
    expiry=DateTime.tryParse(j?['expiry']??''); expected=j?['expected'];
    for(final k in ['qty','cost','incomingLot','why']) field(k,j?[k]??'');
  }
  void changeSource() {
    lot=''; expiry=null; expiredOk=false; expected=null;
    field('incomingLot').clear();
    if (to==site) to='';
  }
  @override
  Widget build(BuildContext c) {
    final b=c.book, now=c.desk.now, incoming=mode=='receive';
    final products=b.items.where((p)=>p.active && p.physical && b.recipeFor(p.id)?.atSale!=true);
    final p=products.where((p)=>p.id==product).firstOrNull;
    final lots=b.eligible(product,site,now,expired:true);
    final which=incoming && p?.tracked==true ? text('incomingLot') : lot;
    final source=lots.where((r)=>r.lot==which).firstOrNull;
    final before=source?.qty??0, q=fixedInput(text('qty'),3);
    final dest=b.eligible(product,to,now,expired:true).where((r)=>r.lot==which).firstOrNull?.qty??0;
    final after=q==null ? null : mode=='count' ? q : incoming ? before+q : before-q;
    final changed=mode=='count' && expected!=null && before!=expected;
    String quantity(int n)=>'${c.qty(n)} ${p?.unit??''}';
    return EditFrame(fingerprint:(mode,product,site,to,lot,supplier,expiry,expiredOk,expected),
      title:c.t('Record stock movement','ثبت گردش انبار'),
      subtitle:c.t('A movement changes stock, not a bill or payment. Record a delivery against its bill when one already exists.',
          'گردش، موجودی را تغییر می‌دهد نه فاکتور یا پرداخت. کالای دارای فاکتور را از همان فاکتور دریافت کنید.'),
      result:()=>result,saveLabel:mode=='transfer'?c.t('Confirm transfer','تأیید انتقال'):c.t('Record movement','ثبت گردش'),
      saveDraft:()=>c.desk.edit(Ability.stock,(b)=>b.saveTaskDraft('movement',{
        'operation':postKey,'mode':mode,'site':site,'to':to,'product':product,'lot':lot,'partyId':supplier,
        'expected':expected??before,'expiry':expiry?.toIso8601String(),for(final k in ['qty','cost','incomingLot','why']) k:text(k)})),
      children:[Pick(c.t('Operation','عملیات'),mode,{
        'receive':c.t('Receive goods','دریافت کالا'),'transfer':c.t('Transfer','انتقال'),
        'count':c.t('Physical count','شمارش فیزیکی'),'issue':c.t('Issue / write off','خروج / ضایعات')},(v)=>setState((){mode=v;expected=null;})),
        Pick(c.t('Product','کالا'),product,{for(final p in products)p.id:'${p.name} · ${p.sku}'},(v)=>setState((){product=v;changeSource();})),
        if(products.isEmpty) Text(c.t('Create a physical catalog item before recording stock.', 'پیش از ثبت موجودی یک کالای فیزیکی در فهرست بسازید.')),
        Pick(mode=='transfer'?c.t('From warehouse','انبار مبدأ'):c.t('Warehouse','انبار'),site,b.siteOptions,(v)=>setState((){site=v;changeSource();})),
        if(mode=='transfer') ...[Pick(c.t('To warehouse','انبار مقصد'),to,{for(final s in b.sites.where((s)=>s!=site))s:b.siteLabel(s)},(v)=>setState(()=>to=v)),
          if(b.sites.length<2) TextButton.icon(icon:const Icon(Icons.add_business_outlined),label:Text(c.t('Add a destination warehouse','افزودن انبار مقصد')),
              onPressed:()async{final key=await editWarehouse(c);if(key!=null && mounted)setState(()=>to=key);})],
        if(incoming) Pick(c.t('Supplier / delivery source','تأمین‌کننده / منبع'),supplier,{'':c.t('Standalone / opening stock','مستقل / اول دوره'),...b.partyOptions(true)},(v)=>setState(()=>supplier=v)),
        if(p?.tracked==true && incoming)...[
          Input(c.t('Lot number','سری ساخت'),field('incomingLot'),changed:(_)=>setState((){})),
          DateField(c.t('Expiry date','تاریخ انقضا'),expiry,(v)=>setState((){expiry=v;expiredOk=false;}),future:true),
          if(expiry!=null && day(expiry!).isBefore(day(now))) CheckboxListTile(contentPadding:EdgeInsets.zero,value:expiredOk,
              onChanged:(v)=>setState(()=>expiredOk=v??false),title:Text(c.t('Receive as non-sellable expired stock','دریافت به‌عنوان موجودی منقضی و غیرقابل فروش')))],
        if(p?.tracked==true && !incoming) Pick(c.t('Existing lot','سری موجود'),lot,
            {for(final r in lots)r.lot:'${r.lot} · ${quantity(r.qty)}'},(v)=>setState((){lot=v;expected=null;})),
        Input('${mode=='count'?c.t('Actual counted','شمارش واقعی'):c.t('Quantity','مقدار')} · ${p?.unit??''}',field('qty'),
            numeric:true,decimals:3,changed:(_)=>setState((){})),
        if(incoming) Input('${c.t('Known unit cost (optional)','بهای واحد (اختیاری)')} · ${b.currency}',field('cost'),requiredValue:false,numeric:true,decimals:b.precision),
        Input(c.t('Reason / delivery reference','دلیل / شمارهٔ رسید'),field('why')),
        if(changed) OutlinedButton(onPressed:()=>setState(()=>expected=before),child:Text(c.t('Balance changed since draft · review and use ${quantity(before)}', 'موجودی پس از ذخیره تغییر کرد · بررسی و استفاده از ${quantity(before)}'))),
        if(p!=null) Facts({c.t('Posting date','تاریخ ثبت'):c.date(now),
          '${mode=='transfer'?c.t('From','از'):c.t('Balance','موجودی')} · ${b.siteLabel(site)}': '${quantity(before)} → ${after==null?'—':quantity(after)}',
          if(mode=='transfer' && to.isNotEmpty) '${c.t('To','به')} · ${b.siteLabel(to)}':'${quantity(dest)} → ${q==null?'—':quantity(dest+q)}'}),
      ],save:()=>c.desk.edit(Ability.stock,(b){
        require(!changed,'Review the changed count balance first.', 'ابتدا موجودی جدید را بررسی کنید.');
        require(p!=null,'Add a physical product first.','ابتدا یک کالا ثبت کنید.');
        final n=number('qty',3);
        if(incoming){
          require(expiry==null || !day(expiry!).isBefore(day(now)) || expiredOk,'Confirm receipt of expired goods.','دریافت کالای منقضی را تأیید کنید.');
          final id=b.resolveParty(b.contact(supplier)?.name??'',true,id:supplier);
          result=b.receive(product,site,n,now,lot:text('incomingLot'),expiry:p!.tracked?expiry:null,cost:text('cost').isEmpty?null:number('cost',b.precision),supplier:b.contact(id)?.name??'',supplierId:id,reason:text('why')).ref;
        }else{
          final src=source??Balance(product,site,lot,null);
          result=mode=='transfer'?b.transfer(src,to,n,text('why'),now):b.countOrIssue(src,n,mode=='count',text('why'),now);
        }
        b.clearTaskDraft('movement');
      },operation:postKey));
  }
}
