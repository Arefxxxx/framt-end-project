import 'package:flutter/material.dart';
import '../../app/context.dart';
import '../../domain/business.dart';
import '../../shared/forms.dart';
import '../../shared/layout.dart';
import '../../shared/ledger.dart';

String abilityName(BuildContext c, Ability a) => c.t(
    [
      'Manage catalog',
      'Move stock / record production',
      'Record sales',
      'Post supplier bills',
      'Manage expenses',
      'Record payments & refunds',
      'Post returns',
      'Manage team',
      'Edit business defaults',
      'Personal preferences'
    ][a.index],
    [
      'مدیریت فهرست',
      'گردش کالا و تولید',
      'ثبت فروش',
      'ثبت فاکتور خرید',
      'مدیریت هزینه',
      'ثبت پرداخت و استرداد',
      'ثبت مرجوعی',
      'مدیریت تیم',
      'تنظیمات کسب‌وکار',
      'ترجیحات شخصی'
    ][a.index]);

class TeamPage extends StatelessWidget {
  const TeamPage({super.key});
  @override
  Widget build(BuildContext c) {
    final b = c.book, can = b.actor.role.allows(Ability.team);
    return WorkPage(
        title: c.t('Workspace team', 'تیم فضای کاری'),
        eyebrow: c.t('WORKSPACE / PEOPLE', 'فضای کاری / اعضا'),
        description: c.t(
            'Local demo memberships. Adding a member does not send an invitation.',
            'عضویت‌ها محلی و نمونه‌اند. با افزودن عضو ایمیلی ارسال نمی‌شود.'),
        actions: [
          OutlinedButton(
              onPressed: () => openPage(c, const RolesPage()),
              child: Text(c.t('Role guide', 'راهنمای نقش‌ها'))),
          if (can)
            addAction(c.t('Add local member', 'افزودن عضو محلی'),
                () => openEditor(c, const MemberEditor()))
        ],
        children: [
          LedgerList(
              contextLabel: c.t('Profile', 'نمایه'),
              statusLabel: c.t('Membership', 'عضویت'),
              label: c.t('Member', 'عضو'),
              valueLabel: c.t('Role', 'نقش'),
              rows: [
                for (final m in b.members)
                  LedgerRow(
                      title: m.name,
                      meta: m.email,
                      extra: m.id == b.actor.id
                          ? c.t('Current profile', 'نمایهٔ فعلی')
                          : '',
                      status: m.active
                          ? c.t('Active', 'فعال')
                          : c.t('Disabled', 'غیرفعال'),
                      tone: m.active ? 2 : 0,
                      value: c.roleName(m.role),
                      icon: Icons.person_outline,
                      open: () => openPage(c, MemberDetails(m.id)))
              ])
        ]);
  }
}

class MemberDetails extends StatelessWidget {
  final String id;
  const MemberDetails(this.id, {super.key});
  @override
  Widget build(BuildContext c) {
    final b = c.book, m = b.members.firstWhere((m) => m.id == id);
    final can = b.actor.role.allows(Ability.team);
    return Detail(
        c.t('Member profile', 'نمایهٔ عضو'),
        WorkPage(
            title: m.name,
            eyebrow: c.roleName(m.role),
            description: m.email,
            actions: [
              if (can)
                addAction(c.t('Edit member', 'ویرایش عضو'),
                    () => openEditor(c, MemberEditor(id: id)),
                    icon: Icons.edit_outlined)
            ],
            children: [
              Surface(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    SectionHead(
                        c.t('Effective permissions', 'دسترسی‌های مؤثر')),
                    for (final a in Ability.values.where(m.role.allows))
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading:
                              const Icon(Icons.check_circle_outline, size: 18),
                          title: Text(abilityName(c, a)))
                  ])),
              if (can)
                TextButton(
                    onPressed: () async {
                      if (!await confirm(
                              c,
                              m.active
                                  ? c.t('Disable member?', 'غیرفعال کردن عضو؟')
                                  : c.t('Reactivate member?', 'فعال کردن عضو؟'),
                              m.name) ||
                          !c.mounted) return;
                      await runLocal(
                          c,
                          () => c.desk.edit(Ability.team, (b) {
                                final member =
                                    b.members.firstWhere((m) => m.id == id);
                                require(
                                    !member.active || id != b.actor.id,
                                    'Switch to another owner before disabling this profile.',
                                    'پیش از غیرفعال کردن، به نمایهٔ مالک دیگری بروید.');
                                require(
                                    !member.active ||
                                        member.role != Role.owner ||
                                        b.members
                                                .where((u) =>
                                                    u.active &&
                                                    u.role == Role.owner)
                                                .length >
                                            1,
                                    'Keep at least one active owner.',
                                    'حداقل یک مالک فعال لازم است.');
                                member.j['active'] = !member.active;
                              }));
                    },
                    child: Text(m.active
                        ? c.t('Disable member', 'غیرفعال کردن عضو')
                        : c.t('Reactivate', 'فعال‌سازی')))
            ]));
  }
}

class MemberEditor extends StatefulWidget {
  final String? id;
  const MemberEditor({super.key, this.id});
  @override
  State<MemberEditor> createState() => _MemberState();
}

class _MemberState extends State<MemberEditor> with Inputs<MemberEditor> {
  Role? role;
  @override
  Widget build(BuildContext c) {
    final b = c.book;
    final m = b.members.where((m) => m.id == widget.id).firstOrNull;
    role ??= m?.role ?? Role.sales;
    return EditFrame(
        title: c.t('Local member', 'عضو محلی'),
        subtitle: c.t(
            'This changes the demo interface, not server authorization.',
            'این تنظیم فقط رابط نمونه را تغییر می‌دهد، نه دسترسی سرور را.'),
        children: [
          Input(
              c.t('Display name', 'نام نمایشی'), field('name', m?.name ?? '')),
          Input(c.t('Email identifier', 'شناسهٔ ایمیل'),
              field('email', m?.email ?? '')),
          Pick(
              c.t('Role', 'نقش'),
              role,
              {for (final r in Role.values) r: c.roleName(r)},
              (v) => setState(() => role = v)),
          Facts({
            c.t('Allowed actions', 'عملیات مجاز'): Ability.values
                .where(role!.allows)
                .map((a) => abilityName(c, a))
                .join(' · ')
          })
        ],
        save: () => c.desk.edit(Ability.team, (b) {
              nameCheck(text('name'));
              final email = normalize(text('email'));
              require(
                  RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) &&
                      !b.members.any((u) =>
                          u.id != widget.id && normalize(u.email) == email),
                  'Use a valid, unique member email.',
                  'ایمیل معتبر و یکتا وارد کنید.');
              final old = b.members.where((u) => u.id == widget.id).firstOrNull;
              require(
                  old == null ||
                      old.role != Role.owner ||
                      !old.active ||
                      role == Role.owner ||
                      b.members
                              .where((u) => u.role == Role.owner && u.active)
                              .length >
                          1,
                  'The last active owner cannot be demoted.',
                  'نقش آخرین مالک فعال قابل تغییر نیست.');
              final change = {
                'name': text('name'),
                'email': email,
                'role': role!.name
              };
              if (old == null) {
                b
                    .rows('members')
                    .add({'id': b.next('MB'), 'active': true, ...change});
              } else {
                old.j.addAll(change);
              }
            }, operation: operation));
  }
}

class RolesPage extends StatefulWidget {
  const RolesPage({super.key});
  @override
  State<RolesPage> createState() => _RolesState();
}

class _RolesState extends State<RolesPage> {
  Role? selected;
  @override
  Widget build(BuildContext c) {
    final r = selected ?? c.book.actor.role;
    return Detail(
        c.t('Role guide', 'راهنمای نقش‌ها'),
        WorkPage(
            title: c.t('Roles & permissions', 'نقش‌ها و دسترسی‌ها'),
            eyebrow: c.t('TEAM / POLICY', 'تیم / سیاست'),
            description: c.t(
                'Local presentation only. Actual shared access requires a backend.',
                'فقط نمایش محلی. کنترل دسترسی مشترک به سرور نیاز دارد.'),
            children: [
              LayoutBuilder(builder: (c, box) {
                if (Theme.of(c).platform == TargetPlatform.windows &&
                    box.maxWidth >= 880 &&
                    MediaQuery.textScalerOf(c).scale(16) <= 22)
                  return const _RoleMatrix();
                return Column(children: [
                  Pick(
                      c.t('Inspect role', 'بررسی نقش'),
                      r,
                      {for (final v in Role.values) v: c.roleName(v)},
                      (v) => setState(() => selected = v)),
                  const SizedBox(height: 16),
                  Surface(
                      child: Column(children: [
                    for (final a in Ability.values)
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(r.allows(a)
                              ? Icons.check_circle_outline
                              : Icons.block_outlined),
                          title: Text(abilityName(c, a)),
                          trailing: Text(r.allows(a)
                              ? c.t('Allowed', 'مجاز')
                              : c.t('Not allowed', 'غیرمجاز')))
                  ]))
                ]);
              })
            ]));
  }
}

class _RoleMatrix extends StatelessWidget {
  const _RoleMatrix();
  @override
  Widget build(BuildContext c) {
    Widget cells(Widget action, List<Widget> roles) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(children: [
          Expanded(flex: 2, child: action),
          for (final cell in roles) Expanded(child: cell)
        ]));
    final view = c.t('View', 'مشاهده'),
        scoped = c.t('Scoped', 'محدود'),
        manage = c.t('Manage', 'مدیریت'),
        none = c.t('None', 'ندارد');
    // Use the same mutation abilities as the editors; a read-only scope is
    // distinct from being able to post a bill, payment, or inventory movement.
    String access(Role r, Ability a) {
      if (r == Role.sales && a == Ability.sale) return scoped;
      if (r.allows(a)) return manage;
      return switch (a) {
        Ability.catalog => r == Role.sales ? scoped : view,
        Ability.stock => r == Role.sales ? scoped : view,
        Ability.sale => r.financial ? view : none,
        Ability.purchase => r == Role.inventory
            ? scoped
            : r.financial
                ? view
                : none,
        Ability.expense => r.financial ? view : none,
        Ability.team => r == Role.manager ? view : none,
        Ability.business => view,
        _ => none
      };
    }

    return Surface(
        padding: EdgeInsets.zero,
        child: Column(children: [
          DecoratedBox(
              decoration: BoxDecoration(color: c.colors.surfaceContainerLow),
              child: cells(
                  Text(c.t('Capability', 'قابلیت'),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  [
                    for (final r in Role.values)
                      Text(c.roleName(r),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w600))
                  ])),
          for (final a in Ability.values) ...[
            const Divider(),
            cells(Text(abilityName(c, a)), [
              for (final r in Role.values)
                Text(access(r, a),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: r.allows(a)
                            ? c.colors.primary
                            : c.colors.onSurfaceVariant,
                        fontWeight:
                            r.allows(a) ? FontWeight.w600 : FontWeight.w400))
            ])
          ],
        ]));
  }
}
