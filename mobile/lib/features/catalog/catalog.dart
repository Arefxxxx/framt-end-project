import 'dart:convert';
import 'dart:ui' as ui;
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../core/format.dart';
import '../../domain/business.dart';
import '../../shared/forms.dart';
import '../../shared/desktop.dart';
import '../../shared/layout.dart';
import '../../shared/ledger.dart';
import '../inventory/inventory.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});
  @override
  State<CatalogPage> createState() => _CatalogState();
}

class _CatalogState extends State<CatalogPage> {
  ItemKind? kind;
  final listKey = GlobalKey();
  String category = '', selected = '';
  bool archive = false;
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final can = b.actor.role.allows(Ability.catalog);
    final items = b.items.where(
      (p) =>
          (kind == null || p.kind == kind) &&
          (category.isEmpty || p.category == category) &&
          p.active != archive &&
          (b.actor.role != Role.sales || p.sellable),
    );
    final desktop = DesktopLayout.windows(c);
    Widget list(bool bounded) => LayoutBuilder(builder: (c, box) {
          final tablet = !desktop &&
              DesktopLayout.split(
                  box.maxWidth, MediaQuery.textScalerOf(c).scale(16));
          final focus = items.where((p) => p.id == selected).firstOrNull;
          String availability(Item p) {
            if (!p.physical) return c.t('Service', 'خدمت');
            if (!b.stock) return c.t('Not tracked', 'پایش نمی‌شود');
            final qty =
                sum(b.sites.map((s) => b.offerable(p.id, s, c.desk.now)));
            return '${c.qty(qty)} ${p.unit}';
          }

          final ledger = LedgerList(
              key: listKey,
              bounded: bounded,
              view: (kind, archive, category),
              inspector: (id) => ItemDetails(id, embedded: true),
              inspectorLabel: c.t('Item details', 'جزئیات قلم'),
              label: c.t('Item / SKU', 'قلم / شناسه'),
              contextLabel: c.t('Category', 'دسته'),
              statusLabel: c.t('Type', 'نوع'),
              supportLabel:
                  c.t('Available · all sites', 'موجود · همهٔ انبارها'),
              valueLabel: c.t('Selling price', 'قیمت فروش'),
              empty: c.t('Add an item or change the selected filters.',
                  'قلمی اضافه کنید یا فیلترها را تغییر دهید.'),
              rows: [
                for (final p in items)
                  LedgerRow(
                      id: p.id,
                      selected: tablet && p.id == focus?.id,
                      thumbnail: p.image == null
                          ? null
                          : ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.memory(base64Decode(p.image!),
                                  width: 36,
                                  height: 36,
                                  cacheWidth: 80,
                                  fit: BoxFit.cover)),
                      title: p.name,
                      meta: '${p.sku} · ${p.unit} ${p.barcode}',
                      extra: p.category.isEmpty ? '—' : p.category,
                      status: c.itemKind(p.kind),
                      supporting: availability(p),
                      value: p.sellable
                          ? c.money(p.price)
                          : c.t('Not for sale', 'غیرقابل فروش'),
                      order: p.sellable ? p.price : null,
                      open: () {
                        if (tablet) {
                          setState(() => selected = p.id);
                        } else {
                          openPage(c, ItemDetails(p.id));
                        }
                      })
              ]);
          if (!tablet || focus == null) return ledger;
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: ledger),
            const SizedBox(width: 24),
            SizedBox(width: 480, child: _ItemInspector(focus))
          ]);
        });
    return WorkPage(
      workbench: desktop ? list : null,
      title: c.t('Products & services', 'کالاها و خدمات'),
      eyebrow: c.t('CATALOG / DIRECTORY', 'فهرست / اقلام'),
      description: c.t(
        'What you sell, purchase and make.',
        'کالاهایی که می‌فروشید، می‌خرید یا تولید می‌کنید.',
      ),
      actions: [
        if (can)
          OutlinedButton(
            onPressed: () => openPage(c, const CategoriesPage()),
            child: Text(c.t('Categories', 'دسته‌ها')),
          ),
        if (can)
          addAction(
            c.t('Add item', 'افزودن قلم'),
            () => openEditor(c, const ItemEditor()),
          ),
      ],
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ChoiceChip(
              label: Text(c.t('All types', 'همهٔ انواع')),
              selected: kind == null,
              onSelected: (_) => setState(() => kind = null),
            ),
            for (final k in ItemKind.values)
              ChoiceChip(
                label: Text(c.itemKind(k)),
                selected: kind == k,
                onSelected: (_) => setState(() => kind = k),
              ),
            ActionChip(
              label: Text(
                category.isEmpty ? c.t('Category', 'دسته') : category,
              ),
              onPressed: () async {
                final s = await choose(c, c.t('Category', 'دسته'), {
                  '': c.t('All categories', 'همهٔ دسته‌ها'),
                  for (final v in b.strings('categories')) v: v,
                });
                if (s != null) setState(() => category = s);
              },
            ),
            if (can)
              FilterChip(
                label: Text(c.t('Archived', 'بایگانی')),
                selected: archive,
                onSelected: (s) => setState(() => archive = s),
              ),
          ],
        ),
        const SizedBox(height: 16),
        if (!desktop) list(false),
      ],
    );
  }
}

class _ItemInspector extends StatelessWidget {
  final Item p;
  const _ItemInspector(this.p);
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    return Surface(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Align(
          alignment: AlignmentDirectional.centerStart,
          child: StatusTag(c.itemKind(p.kind), tone: 1)),
      const SizedBox(height: 14),
      if (p.image != null) ...[
        ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(base64Decode(p.image!),
                height: 100, fit: BoxFit.contain, cacheWidth: 360)),
        const SizedBox(height: 12)
      ],
      Text(p.name, style: Theme.of(c).textTheme.titleLarge),
      Text(p.sku,
          textDirection: TextDirection.ltr,
          style: TextStyle(color: c.colors.onSurfaceVariant)),
      const SizedBox(height: 14),
      const Divider(),
      const SizedBox(height: 8),
      Facts({
        if (p.sellable) c.t('Selling price', 'قیمت فروش'): c.money(p.price),
        c.t('Unit', 'واحد'): p.unit,
        if (p.category.isNotEmpty) c.t('Category', 'دسته'): p.category
      }),
      if (p.physical && b.stock) ...[
        const SizedBox(height: 12),
        Text(c.t('Available by warehouse', 'موجودی هر انبار'),
            style: Theme.of(c).textTheme.titleSmall),
        for (final s in b.sites.take(3))
          Facts({s: '${c.qty(b.offerable(p.id, s, c.desk.now))} ${p.unit}'})
      ],
      const SizedBox(height: 14),
      OutlinedButton.icon(
          onPressed: () => openPage(c, ItemDetails(p.id)),
          icon: const Icon(Icons.open_in_new, size: 16),
          label: Text(c.t('Open item', 'مشاهدهٔ قلم'))),
    ]));
  }
}

class CategoriesPage extends StatelessWidget {
  final bool expense;
  const CategoriesPage({super.key, this.expense = false});
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final key = expense ? 'expenseCategories' : 'categories';
    final ability = expense ? Ability.expense : Ability.catalog;
    return Detail(
      c.t('Categories', 'دسته‌ها'),
      WorkPage(
        eyebrow: c.t('ORGANIZATION', 'سازماندهی'),
        title: expense
            ? c.t('Expense categories', 'گروه‌های هزینه')
            : c.t('Catalog categories', 'گروه‌های کالا'),
        actions: [
          addAction(c.t('Add category', 'افزودن دسته'), () async {
            final name = await askText(c, c.t('Category name', 'نام دسته'));
            if (name == null || !c.mounted) return;
            await runLocal(
              c,
              () => c.desk.edit(ability, (b) {
                nameCheck(name);
                require(
                  !b.strings(key).any((x) => normalize(x) == normalize(name)),
                  'Duplicate category.',
                  'دسته تکراری است.',
                );
                (b.data[key] as List).add(name);
              }),
            );
          }),
        ],
        children: [
          Surface(
            child: Column(
              children: [
                for (final v in b.strings(key))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.folder_outlined),
                    title: Text(v),
                    subtitle: Text(
                      c.t('Workspace category', 'دستهٔ فضای کاری'),
                    ),
                    trailing: IconButton(
                      tooltip: c.t(
                        'Remove unused category',
                        'حذف دستهٔ بدون استفاده',
                      ),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (!await confirm(
                              c,
                              c.t('Remove $v?', 'حذف $v؟'),
                              c.t(
                                'Only unused categories can be removed.',
                                'فقط دسته‌های بدون استفاده حذف می‌شوند.',
                              ),
                            ) ||
                            !c.mounted) return;
                        await runLocal(
                          c,
                          () => c.desk.edit(ability, (b) {
                            require(
                              !(expense
                                  ? b.docs.any((d) => d.category == v) ||
                                      v == 'General'
                                  : b.items.any((p) => p.category == v)),
                              'Category is in use.',
                              'این دسته در حال استفاده است.',
                            );
                            (b.data[key] as List).remove(v);
                          }),
                        );
                      },
                    ),
                  ),
                if (b.strings(key).isEmpty)
                  Empty(
                    c.t('No categories yet', 'هنوز دسته‌ای نیست'),
                    c.t(
                      'Add a category to group related items.',
                      'اقلام مرتبط را در یک دسته قرار دهید.',
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ItemEditor extends StatefulWidget {
  final String? id;
  const ItemEditor({super.key, this.id});
  @override
  State<ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<ItemEditor> with Inputs<ItemEditor> {
  bool init = false,
      fractional = false,
      sell = true,
      buy = true,
      tracked = false;
  ItemKind kind = ItemKind.goods;
  String category = '';
  String? image;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (init) return;
    init = true;
    final p = widget.id == null ? null : context.book.item(widget.id!);
    kind = p?.kind ?? (context.book.stock ? ItemKind.goods : ItemKind.service);
    fractional = p?.fractional ?? false;
    sell = p?.sellable ?? true;
    buy = p?.purchasable ?? true;
    tracked = p?.tracked ?? false;
    category = p?.category ?? '';
    image = p?.image;
    field('name', p?.name ?? '');
    field('sku', p?.sku ?? '');
    field('barcode', p?.barcode ?? '');
    field('unit', p?.unit ?? context.t('pc', 'عدد'));
    final d = context.book.precision;
    field('price', p == null ? '' : fixed(p.price, d));
    field('cost', p?.cost == null ? '' : fixed(p!.cost!, d));
  }

  Future<void> pickImage() async {
    await runLocal(context, () async {
      final f = await openFile(
        acceptedTypeGroups: [
          const XTypeGroup(
            label: 'Image',
            extensions: ['png', 'jpg', 'jpeg'],
            mimeTypes: ['image/png', 'image/jpeg'],
          ),
        ],
      );
      if (f == null) return;
      require(
        await f.length() <= 5 * 1024 * 1024,
        'Choose an image below 5 MiB.',
        'تصویر کوچک‌تر از ۵ مگابایت انتخاب کنید.',
      );
      final bytes = await f.readAsBytes();
      require(
        bytes.length > 8 &&
            ((bytes[0] == 137 && bytes[1] == 80) ||
                (bytes[0] == 255 && bytes[1] == 216)),
        'Choose a PNG or JPEG image.',
        'تصویر PNG یا JPEG انتخاب کنید.',
      );
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        try {
          require(
            descriptor.width * descriptor.height <= 16000000,
            'Choose a smaller image.',
            'تصویر کوچک‌تری انتخاب کنید.',
          );
        } finally {
          descriptor.dispose();
        }
      } finally {
        buffer.dispose();
      }
      if (mounted) setState(() => image = base64Encode(bytes));
    }, notify: false);
  }

  @override
  Widget build(BuildContext c) {
    final b = c.book, d = b.precision;
    return EditFrame(
      fingerprint: (kind, category, fractional, sell, buy, tracked, image),
      title: widget.id == null
          ? c.t('New catalog item', 'قلم جدید')
          : c.t('Edit item', 'ویرایش قلم'),
      subtitle: c.t(
        'Stock is recorded separately. Editing a price never rewrites prior invoices.',
        'موجودی جداگانه ثبت می‌شود. تغییر قیمت روی فاکتورهای گذشته اثر ندارد.',
      ),
      children: [
        Pick(
          c.t('Item type', 'نوع قلم'),
          kind,
          {for (final k in ItemKind.values) k: c.itemKind(k)},
          (v) => setState(() {
            kind = v;
            sell = v != ItemKind.raw;
            if (v == ItemKind.service) tracked = false;
          }),
        ),
        Input(c.t('Item name', 'نام قلم'), field('name')),
        Pair(
          Input('SKU', field('sku'), requiredValue: false),
          Input(
            c.t('Barcode', 'بارکد'),
            field('barcode'),
            requiredValue: false,
          ),
        ),
        Pick(
            c.t('Category', 'دسته'),
            category,
            {
              '': c.t('Uncategorized', 'بدون دسته'),
              for (final s in b.strings('categories')) s: s,
            },
            (v) => setState(() => category = v)),
        Pair(
          Input(c.t('Unit', 'واحد'), field('unit')),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(c.t('Fractional quantities', 'مقدار اعشاری')),
            value: fractional,
            onChanged: (v) => setState(() => fractional = v),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(c.t('Available for sale', 'مجاز برای فروش')),
          value: sell,
          onChanged: (v) => setState(() => sell = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(c.t('Available to purchase', 'مجاز برای خرید')),
          value: buy,
          onChanged: (v) => setState(() => buy = v),
        ),
        if (kind != ItemKind.service)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(c.t('Track lot and expiry', 'ثبت سری ساخت و انقضا')),
            value: tracked,
            onChanged: (v) => setState(() => tracked = v),
          ),
        Pair(
          Input(
            '${c.t('Selling price', 'قیمت فروش')} · ${b.currency}',
            field('price'),
            requiredValue: sell,
            decimals: d,
            numeric: true,
          ),
          Input(
            '${c.t('Reference cost', 'بهای مرجع')} · ${b.currency}',
            field('cost'),
            requiredValue: false,
            decimals: d,
            numeric: true,
          ),
        ),
        if (image != null)
          Image.memory(base64Decode(image!), height: 90, cacheWidth: 200),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: pickImage,
              icon: const Icon(Icons.image_outlined),
              label: Text(c.t('Choose image', 'انتخاب تصویر')),
            ),
            if (image != null)
              TextButton(
                onPressed: () => setState(() => image = null),
                child: Text(c.t('Remove image', 'حذف تصویر')),
              ),
          ],
        ),
      ],
      save: () => c.desk.edit(
        Ability.catalog,
        (b) => b.saveItem(
          id: widget.id,
          name: text('name'),
          sku: text('sku'),
          barcode: text('barcode'),
          kind: kind,
          unit: text('unit'),
          fractional: fractional,
          sellable: sell,
          purchasable: buy,
          tracked: tracked,
          price: number('price', d, optional: !sell),
          cost: text('cost').isEmpty ? null : number('cost', d),
          category: category,
          image: image,
        ),
        operation: operation,
      ),
    );
  }
}

class ItemDetails extends StatelessWidget {
  final String id;
  final bool embedded;
  const ItemDetails(this.id, {super.key, this.embedded = false});
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final p = b.items.where((p) => p.id == id).firstOrNull;
    if (p == null || (b.actor.role == Role.sales && !p.sellable))
      return Detail(
        c.t('Catalog', 'فهرست'),
        Empty(c.t('Item removed', 'قلم حذف شد'), ''),
      );
    final can = b.actor.role.allows(Ability.catalog);
    final body = WorkPage(
      title: p.name,
      eyebrow: '${p.sku} / ${c.itemKind(p.kind)}',
      description: p.category,
      actions: [
        if (can)
          OutlinedButton(
            onPressed: () async {
              if (!await confirm(
                    c,
                    c.t('Change item status?', 'تغییر وضعیت قلم؟'),
                    c.t(
                      'Unused items are deleted; historical items are archived. Archived items can be restored.',
                      'اقلام بدون استفاده حذف و اقلام دارای سابقه بایگانی می‌شوند. اقلام بایگانی قابل بازیابی‌اند.',
                    ),
                  ) ||
                  !c.mounted) return;
              await runLocal(
                c,
                () => c.desk.edit(Ability.catalog, (b) => b.retire(id)),
              );
            },
            child: Text(
              p.active
                  ? c.t('Archive / delete', 'بایگانی / حذف')
                  : c.t('Restore', 'بازیابی'),
            ),
          ),
        if (can)
          addAction(
            c.t('Edit item', 'ویرایش قلم'),
            () => openEditor(c, ItemEditor(id: id)),
            icon: Icons.edit_outlined,
          ),
      ],
      children: [
        Surface(
          child: Column(
            children: [
              if (p.image != null)
                Image.memory(
                  base64Decode(p.image!),
                  height: 120,
                  cacheWidth: 360,
                ),
              Facts({
                c.t('Selling price', 'قیمت فروش'): p.sellable
                    ? c.money(p.price)
                    : c.t('Not for sale', 'غیرقابل فروش'),
                if (b.actor.role != Role.sales)
                  c.t('Reference cost', 'بهای مرجع'): c.money(p.cost),
                if (b.actor.role.financial)
                  c.t(
                    'Indicative margin',
                    'حاشیهٔ سود مرجع',
                  ): p.cost == null || p.price == 0
                      ? '—'
                      : '${fixed(portion(p.price - p.cost!, 1000, p.price), 1, fa: c.fa)}%',
                c.t('Unit', 'واحد'): p.unit,
                'SKU': p.sku,
                c.t('Barcode', 'بارکد'): p.barcode.isEmpty ? '—' : p.barcode,
              }),
            ],
          ),
        ),
        if (p.physical && b.stock) ...[
          const SizedBox(height: 20),
          SectionHead(c.t('By warehouse', 'به تفکیک انبار')),
          const SizedBox(height: 8),
          Surface(
            child: Column(
              children: [
                for (final site in b.sites)
                  ListTile(
                    title: Text(site),
                    trailing: Text(
                      '${c.qty(b.offerable(id, site, c.desk.now))} ${p.unit}',
                    ),
                    onTap: b.actor.role == Role.sales ||
                            b.recipeFor(id)?.atSale == true
                        ? null
                        : () => openPage(c, StockDetail(id, site)),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
    return embedded ? body : Detail(c.t('Item details', 'جزئیات قلم'), body);
  }
}
