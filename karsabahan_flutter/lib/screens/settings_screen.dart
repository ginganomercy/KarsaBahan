import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../data/database.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isExporting = false;
  bool _isImporting = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, size: 20),
          onPressed: () { HapticFeedback.lightImpact(); Navigator.pop(context); },
        ),
        title: const Text('Pengaturan', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.border),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── BACKUP ────────────────────────────────────────────────────────
          _SectionHeader(icon: Icons.backup_rounded, title: 'Backup & Restore'),
          const SizedBox(height: 10),

          _InfoBanner(
            icon: Icons.info_outline_rounded,
            color: AppTheme.accent,
            text: 'Saat uninstall aplikasi, Android 10+ akan menampilkan dialog "Simpan data aplikasi?" '
                'agar data proyek Anda tidak hilang secara permanen.',
          ),
          const SizedBox(height: 12),

          _SettingsTile(
            icon: Icons.upload_rounded,
            iconColor: AppTheme.accentGreen,
            title: 'Export ke JSON',
            subtitle: 'Simpan semua proyek & item ke file backup',
            trailing: _isExporting
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentGreen))
                : const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted, size: 20),
            onTap: _isExporting ? null : _exportJson,
          ),
          const SizedBox(height: 8),

          _SettingsTile(
            icon: Icons.download_rounded,
            iconColor: AppTheme.accent,
            title: 'Import dari JSON',
            subtitle: 'Pulihkan data dari file backup sebelumnya',
            trailing: _isImporting
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accent))
                : const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted, size: 20),
            onTap: _isImporting ? null : _importJson,
          ),
          const SizedBox(height: 24),

          // ── AI INFO ───────────────────────────────────────────────────────
          _SectionHeader(icon: Icons.auto_awesome_rounded, title: 'Status AI'),
          const SizedBox(height: 10),
          _AiStatusCard(),
          const SizedBox(height: 24),

          // ── DANGER ────────────────────────────────────────────────────────
          _SectionHeader(icon: Icons.warning_amber_rounded, title: 'Zona Bahaya', color: AppTheme.accentRed),
          const SizedBox(height: 10),
          _SettingsTile(
            icon: Icons.delete_forever_rounded,
            iconColor: AppTheme.accentRed,
            title: 'Hapus Semua Data',
            subtitle: 'Hapus seluruh proyek dan item secara permanen',
            titleColor: AppTheme.accentRed,
            trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted, size: 20),
            onTap: () => _confirmClearAll(context),
          ),
          const SizedBox(height: 32),

          // ── ABOUT ─────────────────────────────────────────────────────────
          Center(
            child: Column(
              children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.inventory_2_outlined, color: AppTheme.accent, size: 24),
                ),
                const SizedBox(height: 8),
                const Text('KarsaBahan', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
                const Text('v1.0.0 — Offline BOM Consolidator', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Export ────────────────────────────────────────────────────────────────

  Future<void> _exportJson() async {
    setState(() => _isExporting = true);
    HapticFeedback.mediumImpact();

    try {
      final projects = await AppDatabase.instance.getAllProjects();
      final List<Map<String, dynamic>> projectData = [];

      for (final p in projects) {
        final items = await AppDatabase.instance.getProjectItems(p.id);
        projectData.add({
          'name': p.name,
          'description': p.description,
          'created_at': p.createdAt.toIso8601String(),
          'items': items.map((i) => {
            'rawName': i.rawName,
            'quantity': i.quantity.toInt(),
            'unit': i.unit,
            'note': i.note,
            'masterItemId': i.masterItemId,
          }).toList(),
        });
      }

      final backup = {
        'version': 1,
        'app': 'KarsaBahan',
        'exported_at': DateTime.now().toIso8601String(),
        'projects': projectData,
      };

      final jsonStr = const JsonEncoder.withIndent('  ').convert(backup);
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().toString().replaceAll(RegExp(r'[^0-9]'), '').substring(0, 14);
      final file = File('${tempDir.path}/KarsaBahan_backup_$timestamp.json');
      await file.writeAsString(jsonStr, encoding: utf8);

      await SharePlus.instance.share(
        ShareParams(
          text: 'KarsaBahan Backup — $timestamp',
          files: [XFile(file.path, mimeType: 'application/json')],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export gagal: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  // ── Import ────────────────────────────────────────────────────────────────

  Future<void> _importJson() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return;

    setState(() => _isImporting = true);
    HapticFeedback.mediumImpact();

    try {
      final file = File(result.files.single.path!);
      final jsonStr = await file.readAsString(encoding: utf8);
      final data = jsonDecode(jsonStr) as Map<String, dynamic>;

      if (data['app'] != 'KarsaBahan') {
        throw Exception('File bukan backup KarsaBahan yang valid');
      }

      int projectsRestored = 0;
      int itemsRestored = 0;

      for (final p in (data['projects'] as List)) {
        final projectId = await AppDatabase.instance.insertProject(
          ProjectsCompanion.insert(
            name: p['name'] as String,
            description: Value(p['description'] as String? ?? ''),
          ),
        );
        projectsRestored++;

        for (final i in (p['items'] as List)) {
          await AppDatabase.instance.insertProjectItem(
            ProjectItemsCompanion.insert(
              projectId: projectId,
              rawName: i['rawName'] as String,
              quantity: Value((i['quantity'] as num).toDouble()),
              unit: Value(i['unit'] as String? ?? 'pcs'),
              note: Value(i['note'] as String? ?? ''),
              masterItemId: Value(i['masterItemId'] as int?),
            ),
          );
          itemsRestored++;
        }
      }

      HapticFeedback.heavyImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✓ Dipulihkan: $projectsRestored proyek, $itemsRestored item')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import gagal: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isImporting = false);
    }
  }

  // ── Clear All ─────────────────────────────────────────────────────────────

  Future<void> _confirmClearAll(BuildContext context) async {
    final step1 = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        title: const Text('Hapus Semua Data?',
            style: TextStyle(color: AppTheme.accentRed, fontWeight: FontWeight.w700)),
        content: const Text(
          'Semua proyek dan item akan dihapus PERMANEN.\nAksi ini TIDAK BISA dibatalkan.\n\nApakah Anda sudah membuat backup?',
          style: TextStyle(color: AppTheme.textMuted, height: 1.5),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppTheme.accentRed),
            child: const Text('Lanjutkan', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (step1 != true) return;

    // Double confirm
    final step2 = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceCard,
        title: const Text('Konfirmasi Terakhir', style: TextStyle(color: AppTheme.accentRed, fontWeight: FontWeight.w700)),
        content: const Text('Ketuk "HAPUS SEKARANG" untuk menghapus seluruh data secara permanen.',
            style: TextStyle(color: AppTheme.textMuted)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batalkan')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.accentRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('HAPUS SEKARANG'),
          ),
        ],
      ),
    );
    if (step2 != true) return;

    final projects = await AppDatabase.instance.getAllProjects();
    for (final p in projects) {
      await AppDatabase.instance.deleteProject(p.id);
    }

    HapticFeedback.heavyImpact();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ Semua data berhasil dihapus')),
      );
    }
  }
}

// ─── Widgets ──────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  const _SectionHeader({required this.icon, required this.title, this.color = AppTheme.textMuted});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 6),
        Text(title.toUpperCase(),
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;
  final Color titleColor;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
    this.titleColor = AppTheme.textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: onTap != null ? AppTheme.surfaceCard : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: titleColor, fontSize: 14)),
                  Text(subtitle, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _InfoBanner({required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(color: color, fontSize: 12, height: 1.4))),
        ],
      ),
    );
  }
}

class _AiStatusCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: AppDatabase.instance.masterItemCount(),
      builder: (_, snap) {
        final count = snap.data ?? 0;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            children: [
              _AiRow(label: 'Katalog Referensi', value: '$count item', color: AppTheme.accent),
              const SizedBox(height: 8),
              const _AiRow(label: 'Mode Matching', value: 'JW Similarity + TFLite', color: AppTheme.accentGreen),
              const SizedBox(height: 8),
              const _AiRow(label: 'Threshold', value: '0.75 (lebih toleran)', color: AppTheme.accentOrange),
              const SizedBox(height: 8),
              const _AiRow(label: 'Algoritma Fallback', value: 'Jaro-Winkler', color: AppTheme.textMuted),
            ],
          ),
        );
      },
    );
  }
}

class _AiRow extends StatelessWidget {
  final String label, value;
  final Color color;
  const _AiRow({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    );
  }
}
