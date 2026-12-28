import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../core/format.dart';
import '../../domain/business.dart';
import '../../shared/forms.dart';
import '../../shared/layout.dart';
import '../../shared/ledger.dart';
import 'inventory.dart';

Future<String?> editWarehouse(BuildContext c, {String? key}) async {
  final value = await openEditor<Object>(c, WarehouseEditor(placeKey: key));
  return value is String ? value : null;
}

class Warehouses extends StatefulWidget {
  const Warehouses({super.key});
  @override
  State<Warehouses> createState() => _WarehouseDirectoryState();
}

class _WarehouseDirectoryState extends State<Warehouses> {
  bool archived = false;
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    if (!b.stock || b.actor.role == Role.sales) return Detail(c.t('Locations','مکان‌ها'), Empty(
      c.t('Warehouse directory unavailable','فهرست انبار در دسترس نیست'),
      c.t('Check the inventory capability and your workspace role.', 'قابلیت موجودی و نقش فضای کاری را بررسی کنید.')));
    final balances = b.balances();
    return Detail(c.t('Locations', 'مکان‌ها'), WorkPage(
      title: c.t('Warehouses', 'انبارها'), eyebrow: c.t('STOCK / LOCATIONS', 'موجودی / مکان‌ها'),
      description: c.t('The default is a starting point for new tasks. Existing documents keep their own location.',
          'انبار پیش‌فرض فقط برای کارهای جدید است. مکان اسناد قبلی تغییر نمی‌کند.'),
      actions: [if (b.actor.role.allows(Ability.stock)) addAction(c.t('Add warehouse','افزودن انبار'),() async {
        final key = await editWarehouse(c);
        if (key != null && c.mounted) await openPage(c, WarehouseDetails(key));
      })],
      children: [Wrap(spacing: 8,children: [for (final a in [false,true]) ChoiceChip(
        label: Text(a ? c.t('Archived','بایگانی') : c.t('Active','فعال')), selected: a == archived,
        onSelected: (_) => setState(() => archived = a))]), const SizedBox(height: 16)],
      workbench: (bounded) => LedgerList(bounded: bounded,view: archived,label: c.t('Location','انبار'),
        contextLabel: c.t('Location note','توضیح مکان'), statusLabel: c.t('Status','وضعیت'),
        valueLabel: c.t('Stocked items','اقلام دارای موجودی'),inspectorLabel: c.t('Location details','جزئیات انبار'),
        inspector: (key) => WarehouseDetails(key,embedded:true), empty: c.t('No matching locations.', 'انباری با این شرایط نیست.'),
        rows: [for (final w in b.warehouses.where((w) => w.active != archived)) LedgerRow(id: w.key,
          title: w.name, meta: w.note, status: !w.active ? c.t('Archived','بایگانی') : w.key == b.sites.firstOrNull ? c.t('Default','پیش‌فرض') : c.t('Active','فعال'),
          value: digits('${balances.where((r) => r.site == w.key).map((r) => r.item).toSet().length}', c.fa),
          icon: Icons.warehouse_outlined, open: () => openPage(c, WarehouseDetails(w.key))) ]),
    ));
  }
}

class WarehouseDetails extends StatelessWidget {
  final String placeKey;
  final bool embedded;
  const WarehouseDetails(this.placeKey,{super.key, this.embedded = false});
  @override
  Widget build(BuildContext c) {
    final b = c.book, w = b.warehouses.where((w) => w.key == placeKey).firstOrNull;
    if (!b.stock || b.actor.role == Role.sales || w == null) return Detail(c.t('Location','مکان'),
        Empty(c.t('Location unavailable','انبار در دسترس نیست'), ''));
    final can = b.actor.role.allows(Ability.stock), def = b.sites.firstOrNull == placeKey;
    final balances = b.balances().where((r) => r.site == placeKey);
    final signals = b.stockSignals(c.desk.now).where((a) => a.site == placeKey);
    final moves = b.moves.reversed.where((m) => m.site == placeKey).take(5);
    final action = w.active ? c.t('Archive warehouse','بایگانی انبار') : c.t('Restore warehouse','بازیابی انبار');
    final body = WorkPage(title:w.name,eyebrow:c.t('STOCK / LOCATION FILE','موجودی / پروندهٔ انبار'),
      description:w.note, actions:[if (w.active) OutlinedButton(onPressed:()=>openPage(c, Detail(w.name, InventoryPage(initialSite: placeKey))),
          child:Text(c.t('View stock','مشاهدهٔ موجودی'))), if(can && w.active) addAction(c.t('Receive stock','دریافت کالا'),()=>openStockTask(c,site:placeKey))],
      children:[Surface(child:Facts({c.t('Status','وضعیت'):!w.active ? c.t('Archived','بایگانی') : def ? c.t('Default location','انبار پیش‌فرض') : c.t('Active','فعال'),
        c.t('Stocked items','اقلام دارای موجودی'): digits('${balances.map((r)=>r.item).toSet().length}',c.fa),
        c.t('Low-stock lines','ردیف‌های با موجودی کم'):digits('${signals.where((a)=>a.type=='low').length}',c.fa),
        c.t('Expiring / expired lots','سری‌های نزدیک انقضا / منقضی'):digits('${signals.where((a)=>a.type=='expiring').length} / ${signals.where((a)=>a.type=='expired').length}',c.fa)})),
        const SizedBox(height:12), Wrap(spacing:8,runSpacing:6,children:[
          if(can && w.active) ...[OutlinedButton.icon(icon:const Icon(Icons.edit_outlined,size:16),label:Text(c.t('Edit warehouse','ویرایش انبار')),
              onPressed:()=>editWarehouse(c,key:placeKey)), TextButton(onPressed:()=>openStockTask(c,site:placeKey, mode:'transfer'),child:Text(c.t('Transfer stock','انتقال موجودی')))],
          if(can) TextButton(onPressed:()async {
            if(!await confirm(c, '$action · ${w.name}', c.t('Posted movements and their location names are retained.', 'گردش‌های ثبت‌شده و نام انبار آن‌ها حفظ می‌شوند.'), action:action) || !c.mounted) return;
            await runLocal(c,()=>c.desk.edit(Ability.stock,(b)=>b.setWarehouseActive(placeKey,!w.active)));
          },child:Text(action))]),
        const SizedBox(height:18),SectionHead(c.t('Recent movements','آخرین گردش‌ها'),action:TextButton(onPressed:()=>openPage(c,MovementHistory(site:placeKey)),child:Text(c.t('View all','مشاهدهٔ همه')))),
        const SizedBox(height:8),Surface(padding:const EdgeInsets.symmetric(horizontal:16),child:Column(children:[
          for(final m in moves) ListTile(contentPadding:EdgeInsets.zero,title:Text(b.item(m.item).name),
              subtitle:Text('${c.flowName(m.flow)} · ${c.date(m.date,short:true)}'),trailing:Text('${m.qty>0?'+':''}${c.qty(m.qty)} ${b.item(m.item).unit}'),
              onTap:()=>openPage(c,MovementDetail(m.ref))),
          if(moves.isEmpty) Empty(c.t('No stock at this location','موجودی‌ای در این انبار نیست'),c.t('A receipt creates the first stock record.', 'با دریافت کالا اولین گردش ثبت می‌شود.'))]))]);
    return embedded ? body : Detail(c.t('Warehouse details','جزئیات انبار'),body);
  }
}

class WarehouseEditor extends StatefulWidget {
  final String? placeKey;
  const WarehouseEditor({super.key,this.placeKey});
  @override
  State<WarehouseEditor> createState()=>_WarehouseEditorState();
}
class _WarehouseEditorState extends State<WarehouseEditor> with Inputs<WarehouseEditor> {
  bool? preferred;
  String? result;
  @override
  Widget build(BuildContext c) {
    final b=c.book,w=b.warehouses.where((w)=>w.key==widget.placeKey).firstOrNull;
    final isDefault=b.sites.isEmpty || (w!=null && b.sites.first==w.key);
    return EditFrame(title:w==null?c.t('New warehouse','انبار جدید'):c.t('Edit warehouse','ویرایش انبار'),
      subtitle:c.t('Describe the location here. Record quantities separately in Inventory.', 'این‌جا مشخصات مکان را وارد کنید. ثبت مقدار در بخش موجودی انجام می‌شود.'),
      fingerprint:preferred,saveLabel:c.t('Save warehouse','ذخیرهٔ انبار'),result:()=>result,
      children:[Input(c.t('Warehouse name','نام انبار'),field('name',w?.name??''),autofocus:true),
        Input(c.t('Location note (optional)','توضیح مکان (اختیاری)'),field('note',w?.note??''),lines:2,requiredValue:false),
        SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(c.t('Default for new stock tasks','پیش‌فرض کارهای جدید موجودی')),
          value:preferred??isDefault, onChanged:isDefault?null:(v)=>setState(()=>preferred=v))],
      save:()=>c.desk.edit(Ability.stock,(b){result=b.saveWarehouse(key:widget.placeKey,name:text('name'),note:text('note'),makeDefault:preferred??isDefault);},operation:operation));
  }
}
