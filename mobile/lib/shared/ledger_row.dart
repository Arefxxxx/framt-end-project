import 'package:flutter/material.dart';

class LedgerRow {
  final String title, meta, value, status, extra, supporting;
  final String? id, dateLabel, reference;
  final DateTime? date;
  final num? order;
  final bool selected;
  final Widget? thumbnail;
  final VoidCallback open;
  final IconData icon;
  final int tone;
  const LedgerRow({
    required this.title,
    required this.meta,
    required this.value,
    required this.open,
    this.id,
    this.date,
    this.dateLabel,
    this.reference,
    this.supporting = '',
    this.status = '',
    this.extra = '',
    this.order,
    this.selected = false,
    this.thumbnail,
    this.tone = 0,
    this.icon = Icons.receipt_long_outlined,
  });
}
