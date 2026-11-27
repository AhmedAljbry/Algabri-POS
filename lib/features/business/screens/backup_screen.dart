import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/appearance.dart';
import '../../../data/local/database_provider.dart';
import '../../../services/local_documents.dart';
import '../../../shared/widgets/field_dialog.dart';
import '../../pos/providers/cart_provider.dart';
import '../providers/backup_provider.dart';

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _busy = false;
  String? _message;

  Future<void> _run(bool restore) async {
    final tr = context.tr;
    final answers = await requestFields(
      context,
      restore
          ? tr('Restore backup', 'استعادة نسخة احتياطية')
          : tr('Export encrypted backup', 'تصدير نسخة مشفّرة'),
      [field(tr('Backup password', 'كلمة مرور النسخة'), secret: true)],
      description: restore
          ? tr(
              'Restoring replaces current business records after validation. An encrypted safety copy is saved on this device first.',
              'تستبدل الاستعادة سجلات النشاط الحالية بعد التحقق، وتحفظ أولًا نسخة أمان مشفّرة على الجهاز.',
            )
          : tr(
              'Use at least 12 characters. Store the password separately from the backup.',
              'استخدم ١٢ حرفًا على الأقل. احفظ كلمة المرور في مكان منفصل عن النسخة.',
            ),
      confirmLabel: tr('Choose file', 'اختر ملفًا'),
    );
    if (answers == null || !mounted) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    final service = ref.read(backupServiceProvider);
    try {
      if (restore) {
        final bytes = await LocalDocuments.open('application/octet-stream');
        if (bytes == null || !mounted) return;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              context.tr(
                'Replace current business records?',
                'هل تريد استبدال سجلات النشاط الحالية؟',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(context.tr('Cancel', 'إلغاء')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(context.tr('Restore', 'استعادة')),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
        await service.restore(bytes, answers.single);
        if (!mounted) return;
        ref.read(cartProvider.notifier).clear();
        ref.invalidate(saleSettingsProvider);
        ref.invalidate(categoriesProvider);
        setState(
          () => _message = tr(
            'Restored. The encrypted safety copy remains on this device.',
            'تمت الاستعادة. نسخة الأمان المشفّرة محفوظة على هذا الجهاز.',
          ),
        );
      } else {
        final saved = await service.export(answers.single);
        if (saved && mounted) {
          setState(
            () => _message = tr(
              'Encrypted backup saved.',
              'تم حفظ النسخة المشفّرة.',
            ),
          );
        }
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _message = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = tr(
            'The file operation failed.',
            'تعذّرت العملية على الملف.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _configureSchedule(bool enabled) async {
    final tr = context.tr;
    final schedule = ref.read(backupScheduleProvider);
    String? password;
    if (enabled) {
      final input = await requestFields(
        context,
        tr('Enable daily local backups', 'تفعيل النسخ المحلية اليومية'),
        [field(tr('Backup password', 'كلمة مرور النسخة'), secret: true)],
        description: tr(
          'A copy is created once a day while the owner is signed in. Keep this password to restore exported copies.',
          'تُنشأ نسخة يوميًا عندما يكون المالك مسجّل الدخول. احتفظ بكلمة المرور لاستعادة النسخ المصدّرة.',
        ),
      );
      if (input == null || !mounted) return;
      password = input.single;
    }
    setState(() => _busy = true);
    try {
      if (password != null) {
        await schedule.enable(password);
        await schedule.runIfDue();
      } else {
        await schedule.disable();
      }
      if (mounted) {
        setState(
          () => _message = enabled
              ? tr(
                  'Daily local backups enabled.',
                  'تم تفعيل النسخ المحلية اليومية.',
                )
              : tr(
                  'Daily local backups disabled.',
                  'تم تعطيل النسخ المحلية اليومية.',
                ),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _message = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportLatest(bool scheduled) async {
    final tr = context.tr;
    final service = ref.read(backupScheduleProvider);
    setState(() => _busy = true);
    try {
      final exported = await service.exportLatest(scheduled: scheduled);
      if (mounted) {
        setState(
          () => _message = exported
              ? tr('Copy exported.', 'تم تصدير النسخة.')
              : tr('No copy was exported.', 'لم تُصدّر أي نسخة.'),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = tr(
            'Could not export the copy.',
            'تعذّر تصدير النسخة.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        context.tr('Backup and restore', 'النسخ الاحتياطي والاستعادة'),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          context.tr(
            'Keep an encrypted backup outside this device. Uninstalling the app or losing the device can erase access to your records.',
            'احتفظ بنسخة مشفّرة خارج هذا الجهاز. قد يؤدي حذف التطبيق أو فقدان الجهاز إلى فقدان الوصول إلى السجلات.',
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: _busy ? null : () => _run(false),
          icon: const Icon(Icons.save_alt),
          label: Text(context.tr('Export backup', 'تصدير نسخة احتياطية')),
        ),
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _run(true),
          icon: const Icon(Icons.restore),
          label: Text(context.tr('Restore backup', 'استعادة نسخة احتياطية')),
        ),
        const Divider(),
        FutureBuilder<bool>(
          future: ref.read(backupScheduleProvider).enabled,
          builder: (context, snapshot) => SwitchListTile(
            title: Text(
              context.tr('Daily backups', 'النسخ الاحتياطية اليومية'),
            ),
            subtitle: Text(
              context.tr(
                'Runs while the owner is signed in.',
                'تعمل أثناء تسجيل دخول المالك.',
              ),
            ),
            value: snapshot.data ?? false,
            onChanged: _busy || !snapshot.hasData ? null : _configureSchedule,
          ),
        ),
        OutlinedButton(
          onPressed: _busy ? null : () => _exportLatest(true),
          child: Text(
            context.tr('Export latest daily copy', 'تصدير أحدث نسخة يومية'),
          ),
        ),
        OutlinedButton(
          onPressed: _busy ? null : () => _exportLatest(false),
          child: Text(
            context.tr('Export latest safety copy', 'تصدير أحدث نسخة أمان'),
          ),
        ),
        if (_busy) const LinearProgressIndicator(),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(_message!),
          ),
      ],
    ),
  );
}
