import 'package:flutter/material.dart';
import '../app/context.dart';
import '../domain/business.dart';
import 'forms.dart';

/// An interrupted task belongs to one member, workspace and source record.
/// Opening a picker or resuming the form must never post the saved inputs.
Future<Object?> openDraftTask(BuildContext c, String task, Ability permission,
    Widget Function(Json? saved) editor, {bool withReview = false}) async {
  if (!c.book.actor.role.allows(permission)) return null;
  Json? saved = c.book.taskDraft(task);
  if (saved != null) {
    final resume = await choose(c, c.t('Continue a saved draft?', 'پیش‌نویس ذخیره‌شده ادامه یابد؟'), {
      true: c.t('Resume saved draft', 'ادامهٔ پیش‌نویس ذخیره‌شده'),
      false: c.t('Discard draft and start again', 'حذف پیش‌نویس و شروع مجدد'),
    });
    if (!c.mounted || resume == null) return null;
    if (!resume) {
      if (!await confirm(c, c.t('Discard saved draft?', 'حذف پیش‌نویس؟'),
          c.t('Only the saved inputs for this task will be removed.', 'فقط ورودی‌های ذخیره‌شدهٔ همین کار حذف می‌شوند.'),
          action: c.t('Discard draft', 'حذف پیش‌نویس')) || !c.mounted) return null;
      if (!await runLocal(c, () => c.desk.edit(permission, (b) => b.clearTaskDraft(task)), notify: false) || !c.mounted) return null;
      saved = null;
    }
  }
  return openEditor<Object>(c, editor(saved), withReview: withReview);
}
