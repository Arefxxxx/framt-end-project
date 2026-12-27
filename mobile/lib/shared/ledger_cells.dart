import 'package:flutter/material.dart';
import '../app/context.dart';
import 'layout.dart';
import 'ledger_row.dart';

/// A single column definition aligns headers and cells. Drop optional columns
/// before switching to a summary; never hide a value behind horizontal scroll.
class LedgerColumns {
  final bool date, context, status, supporting;
  const LedgerColumns(
      {required this.date,
      required this.context,
      required this.status,
      required this.supporting});
  Widget cells(
          {required Widget identity,
          Widget? dateCell,
          Widget? contextCell,
          Widget? statusCell,
          Widget? supportingCell,
          required Widget value,
          Widget? arrow}) =>
      Row(children: [
        Expanded(flex: 4, child: identity),
        if (date) Expanded(flex: 2, child: dateCell!),
        if (context) Expanded(flex: 2, child: contextCell!),
        if (status) Expanded(flex: 2, child: statusCell!),
        if (supporting) Expanded(flex: 2, child: supportingCell!),
        Expanded(flex: 2, child: value),
        SizedBox(width: 22, child: arrow),
      ]);
  Widget record(BuildContext c, LedgerRow r, {required bool table}) {
    final muted = TextStyle(color: c.colors.onSurfaceVariant, fontSize: 12);
    final identity = Row(children: [
      if (r.thumbnail != null) ...[r.thumbnail!, const SizedBox(width: 10)],
      Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
            Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(date && r.reference != null ? r.reference! : r.meta,
                style: muted)
          ]))
    ]);
    final value = Text(r.value,
        textAlign: TextAlign.end,
        style: const TextStyle(fontWeight: FontWeight.w600));
    final state = r.status.isEmpty
        ? const SizedBox.shrink()
        : StatusTag(r.status, tone: r.tone);
    if (table)
      return cells(
          identity: identity,
          dateCell: Text(r.dateLabel ?? ''),
          contextCell: Text(r.extra),
          statusCell:
              Align(alignment: AlignmentDirectional.centerStart, child: state),
          supportingCell: Text(r.supporting),
          value: value,
          arrow: Icon(Icons.chevron_right,
              size: 16, color: c.colors.onSurfaceVariant));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 3, child: identity),
        const SizedBox(width: 8),
        Flexible(
            flex: 2,
            child:
                Align(alignment: AlignmentDirectional.centerEnd, child: value))
      ]),
      if (r.extra.isNotEmpty || r.status.isNotEmpty) ...[
        const SizedBox(height: 5),
        Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (r.status.isNotEmpty) state,
              if (r.extra.isNotEmpty) Text(r.extra, style: muted)
            ])
      ]
    ]);
  }
}
