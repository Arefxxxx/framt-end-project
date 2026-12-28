import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app/context.dart';
import '../core/format.dart';
import '../domain/business.dart';
import 'layout.dart';
import 'desktop.dart';

mixin Inputs<T extends StatefulWidget> on State<T> {
  final _inputs = <String, TextEditingController>{};
  final operation = 'edit-${DateTime.now().microsecondsSinceEpoch}';
  TextEditingController field(String key, [String initial = '']) =>
      _inputs.putIfAbsent(key, () => TextEditingController(text: initial));
  String text(String key) => field(key).text.trim();
  int number(String key, int places, {bool optional = false}) {
    if (optional && text(key).isEmpty) return 0;
    final v = fixedInput(text(key), places);
    if (v == null)
      throw const RuleError(
        'Enter a valid number with the permitted precision.',
        'عدد را با دقت مجاز وارد کنید.',
      );
    return v;
  }

  @override
  void dispose() {
    for (final c in _inputs.values) {
      c.dispose();
    }
    super.dispose();
  }
}

class Input extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool requiredValue, secret, numeric, autofocus;
  final int? decimals;
  final FormFieldValidator<String>? validate;
  final TextInputType? keyboard;
  final TextDirection? direction;
  final String? hint;
  final ValueChanged<String>? changed;
  final int lines;
  const Input(
    this.label,
    this.controller, {
    super.key,
    this.requiredValue = true,
    this.secret = false,
    this.numeric = false,
    this.decimals,
    this.hint,
    this.changed,
    this.lines = 1,
    this.autofocus = false,
    this.validate,
    this.keyboard,
    this.direction,
  });
  @override
  Widget build(BuildContext c) => TextFormField(
        controller: controller,
        autofocus: autofocus,
        obscureText: secret,
        maxLines: secret ? 1 : lines,
        onChanged: changed,
        textDirection: direction,
        keyboardType: keyboard ?? (numeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : null),
        decoration: InputDecoration(
          labelText: label,
          helperText: hint,
          helperMaxLines: 3,
          errorMaxLines: 3,
        ),
        validator: (s) {
          if ((s ?? '').trim().isEmpty)
            return requiredValue
                ? c.t('This field is required.', 'این فیلد الزامی است.')
                : null;
          if (decimals != null && fixedInput(s!, decimals!) == null)
            return c.t(
              'Check the number and decimal places.',
              'عدد و تعداد اعشار را بررسی کنید.',
            );
          return validate?.call(s);
        },
      );
}

class Pick<T> extends StatelessWidget {
  final String label;
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T> change;
  const Pick(this.label, this.value, this.options, this.change, {super.key});
  @override
  Widget build(BuildContext c) => DropdownButtonFormField<T>(
        isExpanded: true,
        value: options.containsKey(value) ? value : null,
        decoration: InputDecoration(labelText: label, errorMaxLines: 3),
        items: [
          for (final e in options.entries)
            DropdownMenuItem<T>(
              value: e.key,
              child: Text(e.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (v) {
          if (v != null) change(v);
        },
        validator: (v) => v == null
            ? c.t('Choose an option.', 'یک گزینه انتخاب کنید.')
            : null,
      );
}

class EditFrame extends StatefulWidget {
  final String title, subtitle, saveLabel;
  final List<Widget> children;
  final Widget? review;
  final Future<void> Function() save;
  final Future<void> Function()? saveDraft;
  final Future<bool> Function()? confirmSave;
  final Object? Function()? result;
  final bool transient;
  final Object? fingerprint;
  const EditFrame({
    super.key,
    required this.title,
    this.subtitle = '',
    required this.children,
    required this.save,
    this.saveLabel = '',
    this.saveDraft,
    this.confirmSave,
    this.result,
    this.transient = false,
    this.fingerprint,
    this.review,
  });
  @override
  State<EditFrame> createState() => _EditFrameState();
}

class _EditFrameState extends State<EditFrame> {
  final form = GlobalKey<FormState>();
  bool busy = false, dirty = false, closing = false;
  String? error;
  @override
  void didUpdateWidget(EditFrame old) {
    super.didUpdateWidget(old);
    if (!busy && widget.fingerprint != old.fingerprint) dirty = true;
  }

  Future<void> leave() async {
    if (busy || closing) return;
    if (dirty && widget.saveDraft != null) {
      final action = await showDialog<String>(
          context: context,
          builder: (c) => AlertDialog(
                  title: Text(c.t('Leave this draft?', 'خروج از پیش‌نویس؟')),
                  content: Text(c.t(
                      'Keep these edits on the device, or leave without changing the saved version.',
                      'تغییرات را در دستگاه نگه دارید یا بدون تغییر نسخهٔ ذخیره‌شده خارج شوید.')),
                  actions: [
                    TextButton(
                        autofocus: true,
                        onPressed: () => Navigator.pop(c),
                        child: Text(c.t('Keep editing', 'ادامهٔ ویرایش'))),
                    TextButton(
                        onPressed: () => Navigator.pop(c, 'discard'),
                        child:
                            Text(c.t('Discard edits', 'کنار گذاشتن تغییرات'))),
                    FilledButton(
                        onPressed: () => Navigator.pop(c, 'save'),
                        child: Text(c.t('Save draft', 'ذخیرهٔ پیش‌نویس')))
                  ]));
      if (!mounted || action == null) return;
      if (action == 'save') {
        await submit(true);
        return;
      }
      setState(() => closing = true);
      Navigator.pop(context);
      return;
    }
    if (!dirty ||
        await confirm(
          context,
          context.t(
            'Discard unsaved changes?',
            'تغییرات ذخیره‌نشده کنار گذاشته شوند؟',
          ),
          context.t(
            'Your previously saved records will not change.',
            'سوابق ذخیره‌شده تغییر نمی‌کنند.',
          ),
          action: context.t('Discard', 'کنار گذاشتن'),
        )) {
      if (mounted) {
        setState(() => closing = true);
        Navigator.pop(context);
      }
    }
  }

  Future<void> submit(bool draft) async {
    if (busy || closing) return;
    final invalid = draft ? null : form.currentState?.validateGranularly();
    if (!draft && (invalid == null || invalid.isNotEmpty)) {
      final field = invalid?.firstOrNull;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && field != null && field.mounted)
          Scrollable.ensureVisible(field.context, alignment: .14);
      });
      setState(
        () => error = context.t(
          'Review the highlighted fields.',
          'فیلدهای مشخص‌شده را بررسی کنید.',
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (!draft && widget.confirmSave != null && !await widget.confirmSave!())
        return;
      if (!mounted) return;
      await (draft ? widget.saveDraft! : widget.save)();
      if (!mounted) return;
      setState(() => closing = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            draft
                ? context.t('Draft saved on this device', 'پیش‌نویس ذخیره شد')
                : widget.transient
                    ? context.t('Line updated', 'ردیف به‌روز شد')
                    : context.t(
                        'Saved on this device', 'در این دستگاه ذخیره شد'),
          ),
        ),
      );
      Navigator.pop(context, draft ? true : (widget.result?.call() ?? true));
    } catch (e) {
      if (mounted) setState(() => error = problem(context, e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Widget footer(BuildContext c) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null)
              Semantics(
                  liveRegion: true,
                  child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(error!,
                          style: TextStyle(color: c.colors.error)))),
            if (busy) const LinearProgressIndicator(),
            Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.end,
                children: [
                  TextButton(
                      onPressed: busy ? null : leave,
                      child: Text(c.t('Cancel', 'انصراف'))),
                  if (widget.saveDraft != null)
                    OutlinedButton(
                        onPressed: busy ? null : () => submit(true),
                        child: Text(c.t('Save draft', 'ذخیرهٔ پیش‌نویس'))),
                  Tooltip(
                      message: widget.transient
                          ? c.t('Use line · Ctrl+Enter',
                              'تأیید ردیف · Ctrl+Enter')
                          : c.t('Save · Ctrl+Enter', 'ثبت · Ctrl+Enter'),
                      child: FilledButton(
                          onPressed: busy ? null : () => submit(false),
                          child: Text(busy
                              ? c.t('Saving…', 'در حال ذخیره…')
                              : widget.saveLabel.isEmpty
                                  ? c.t('Save', 'ذخیره')
                                  : widget.saveLabel))),
                ])
          ]);
  Widget contents(BuildContext c, BoxConstraints box) {
    final windows = DesktopLayout.windows(c);
    final pinned = windows &&
        box.maxHeight >= 390 &&
        MediaQuery.textScalerOf(c).scale(16) <= 24;
    final dual = pinned &&
        widget.review != null &&
        DesktopLayout.split(
            box.maxWidth - 48, MediaQuery.textScalerOf(c).scale(16));
    final fields = Form(
        key: form,
        onChanged: () {
          if (!dirty) setState(() => dirty = true);
        },
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (widget.subtitle.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Text(widget.subtitle,
                    style: TextStyle(color: c.colors.onSurfaceVariant))),
          for (final child in widget.children) ...[
            AbsorbPointer(absorbing: busy, child: child),
            const SizedBox(height: 16)
          ],
        ]));
    final formSurface = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Surface(child: fields));
    final scroller = SingleChildScrollView(
        primary: false,
        controller: scroll,
        padding: EdgeInsets.all(dual ? 0 : 20),
        child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      formSurface,
                      if (!dual && widget.review != null) ...[
                        const SizedBox(height: 12),
                        widget.review!
                      ],
                      if (!pinned) ...[const SizedBox(height: 12), footer(c)]
                    ]))));
    final body = dual
        ? Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 968),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: scroller),
                          const SizedBox(width: 24),
                          SizedBox(
                              width: 304,
                              child: SingleChildScrollView(
                                  primary: false, child: widget.review!))
                        ]))))
        : scroller;
    return pinned
        ? Column(children: [
            Expanded(child: body),
            const Divider(),
            Material(
                color: c.colors.surface,
                child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    child: footer(c)))
          ])
        : body;
  }

  @override
  Widget build(BuildContext c) => CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.enter, control: true):
                () => submit(false),
            const SingleActivator(LogicalKeyboardKey.keyS, control: true): () =>
                submit(widget.saveDraft != null),
            const SingleActivator(LogicalKeyboardKey.escape): leave,
            const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true):
                leave
          },
          child: Focus(
              autofocus: true,
              child: PopScope(
                  canPop: closing || (!dirty && !busy),
                  onPopInvokedWithResult: (p, _) {
                    if (!p) leave();
                  },
                  child: Scaffold(
                      appBar: AppBar(
                          leading: IconButton(
                              icon: const BackButtonIcon(),
                              tooltip: c.t('Back', 'بازگشت'),
                              onPressed: busy ? null : leave),
                          title: Text(widget.title)),
                      body:
                          SafeArea(child: LayoutBuilder(builder: contents))))));
}

class Pair extends StatelessWidget {
  final Widget first, second;
  const Pair(this.first, this.second, {super.key});
  @override
  Widget build(BuildContext c) => LayoutBuilder(
        builder: (c, b) =>
            b.maxWidth >= 460 && MediaQuery.textScalerOf(c).scale(14) < 21
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: first),
                      const SizedBox(width: 12),
                      Expanded(child: second),
                    ],
                  )
                : Column(children: [first, const SizedBox(height: 12), second]),
      );
}

Future<String?> askText(
  BuildContext c,
  String label, {
  String initial = '',
}) async {
  return showDialog<String>(context: c, builder: (d) => _Ask(label, initial));
}

class _Ask extends StatefulWidget {
  final String label, initial;
  const _Ask(this.label, this.initial);
  @override
  State<_Ask> createState() => _AskState();
}

class _AskState extends State<_Ask> with Inputs<_Ask> {
  @override
  Widget build(BuildContext c) => AlertDialog(
        title: Text(widget.label),
        content: Input(widget.label, field('v', widget.initial)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(c.t('Cancel', 'انصراف')),
          ),
          FilledButton(
            onPressed: () {
              if (text('v').isNotEmpty) Navigator.pop(c, text('v'));
            },
            child: Text(c.t('Continue', 'ادامه')),
          ),
        ],
      );
}

Future<T?> choose<T>(
  BuildContext c,
  String title,
  Map<T, String> choices,
) async {
  Widget content(BuildContext ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
                title: Text(title, style: Theme.of(ctx).textTheme.titleLarge)),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final e in choices.entries)
                    ListTile(
                      title: Text(e.value),
                      onTap: () => Navigator.pop(ctx, e.key),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
  if (!DesktopLayout.windows(c) && MediaQuery.sizeOf(c).width < 650)
    return showModalBottomSheet<T>(
      context: c,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (d) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(d).height * .75,
        ),
        child: content(d),
      ),
    );
  return showDialog<T>(
    context: c,
    builder: (d) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440, maxHeight: 540),
        child: content(d),
      ),
    ),
  );
}
