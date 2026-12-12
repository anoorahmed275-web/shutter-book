import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/backup_service.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/common/app_button.dart';

/// Settings → Backup & Transfer. Exports all on-device data to a JSON file and
/// imports such a file on another (or the same) device.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

enum _ExportTarget { save, share }

class _BackupScreenState extends ConsumerState<BackupScreen> {
  bool _exporting = false;
  bool _importing = false;

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // --- Export -------------------------------------------------------------

  Future<void> _export() async {
    if (_exporting || _importing) return;
    final target = await showModalBottomSheet<_ExportTarget>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.save_alt_outlined),
              title: const Text('Save to device'),
              subtitle: const Text('Choose a folder such as Downloads'),
              onTap: () => Navigator.of(ctx).pop(_ExportTarget.save),
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Share file'),
              subtitle: const Text('Send via WhatsApp, Email, Drive…'),
              onTap: () => Navigator.of(ctx).pop(_ExportTarget.share),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (target == null) return;

    setState(() => _exporting = true);
    try {
      if (target == _ExportTarget.save) {
        final path = await FilePicker.platform.saveFile(
          dialogTitle: 'Save backup',
          fileName: BackupService.fileName(),
          bytes: BackupService.exportBytes(),
        );
        if (path != null) _snack('Backup saved');
      } else {
        final file = await BackupService.writeTempFile();
        await Share.shareXFiles(
          [XFile(file.path, mimeType: 'application/json')],
          subject: 'PVG App backup',
        );
      }
    } catch (e) {
      _snack('Could not export the backup: $e');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  // --- Import -------------------------------------------------------------

  Future<void> _import() async {
    if (_exporting || _importing) return;
    setState(() => _importing = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'Choose a backup file',
        type: FileType.any,
        withData: true,
      );
      final bytes = result?.files.single.bytes;
      if (bytes == null) return; // cancelled

      final ParsedBackup backup;
      try {
        backup = BackupService.parse(bytes);
      } on BackupException catch (e) {
        _snack(e.message);
        return;
      }

      if (!mounted) return;
      final confirmed = await _confirmImport(backup);
      if (confirmed != true) return;

      final summary = await BackupService.restore(ref, backup);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Backup restored'),
          content: Text('${summary.orders} bookings, '
              '${summary.customers} customers, '
              '${summary.payments} payments and '
              '${summary.categories} categories are now on this device.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Done')),
          ],
        ),
      );
    } on BackupException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('Could not import the backup: $e');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<bool?> _confirmImport(ParsedBackup b) {
    final live = b.orders.where((o) => o.deletedAt == null).length;
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Replace data on this device?'),
        content:
            Text('This backup contains $live bookings, ${b.customers.length} '
                'customers and ${b.payments.length} payments.\n\n'
                'Importing replaces everything currently on this device. '
                'Export a backup first if you want to keep it.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Import')),
        ],
      ),
    );
  }

  // --- UI -----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Backup & Transfer')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: [
          Center(
            child: Icon(Icons.folder_copy_outlined,
                size: 72, color: theme.colorScheme.onSurface),
          ),
          AppSpacing.gapLg,
          Text('Move your studio to another device',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700)),
          AppSpacing.gapMd,
          Text(
            'Everything is saved on this device. Export a backup, transfer '
            'the JSON file, then open Backup & Transfer on the other device '
            'to import it. No account or internet connection is required.',
            style: theme.textTheme.bodyLarge,
          ),
          AppSpacing.gapMd,
          Text(
            'Includes your studio profile, customers, bookings, payments, '
            'categories, Recycle Bin and preferences. Backups contain '
            'personal information; store and share them with care. Files '
            'referenced by device paths must be transferred separately.',
            style: theme.textTheme.bodyLarge,
          ),
          AppSpacing.gapXl,
          AppButton(
            label: 'Export backup',
            icon: Icons.file_upload_outlined,
            loading: _exporting,
            onPressed: _export,
          ),
          AppSpacing.gapMd,
          AppButton(
            label: _importing ? 'Importing…' : 'Import backup',
            icon: Icons.file_download_outlined,
            secondary: true,
            onPressed: _import,
          ),
        ],
      ),
    );
  }
}
