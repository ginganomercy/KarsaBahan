import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/database.dart';
import '../theme/app_theme.dart';
import 'add_item_screen.dart';
import 'consolidation_screen.dart';

/// Shows all items in a project with ability to add, edit qty, delete, and consolidate
class ProjectDetailScreen extends StatelessWidget {
  final Project project;
  const ProjectDetailScreen({super.key, required this.project});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, size: 20),
          onPressed: () { HapticFeedback.lightImpact(); Navigator.pop(context); },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(project.name,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: AppTheme.textPrimary)),
            if (project.description.isNotEmpty)
              Text(project.description,
                  style: const TextStyle(fontSize: 11, color: AppTheme.textMuted, fontWeight: FontWeight.w400)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Konsolidasi',
            icon: const Icon(Icons.merge_type_rounded, color: AppTheme.accent),
            onPressed: () async {
              HapticFeedback.mediumImpact();
              final others = await AppDatabase.instance.getAllProjects();
              if (!context.mounted) return;
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => ConsolidationScreen(initialProject: project, allProjects: others),
              ));
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.border),
        ),
      ),
      body: StreamBuilder<List<ProjectItem>>(
        stream: AppDatabase.instance.watchProjectItems(project.id),
        builder: (context, snapshot) {
          final items = snapshot.data ?? [];

          if (items.isEmpty) {
            return _EmptyProjectState(
              onAdd: () => _goAddItem(context),
            );
          }

          // Group by domain for display
          return Column(
            children: [
              _SummaryBar(items: items),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _ItemTile(
                    item: items[i],
                    onDelete: () async {
                      HapticFeedback.mediumImpact();
                      await AppDatabase.instance.deleteProjectItem(items[i].id);
                    },
                    onEdit: () => _editItem(context, items[i]),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _goAddItem(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Item', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }

  void _goAddItem(BuildContext context) {
    HapticFeedback.mediumImpact();
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => AddItemScreen(projectId: project.id),
    ));
  }

  Future<void> _editItem(BuildContext context, ProjectItem item) async {
    final nameCtrl = TextEditingController(text: item.rawName);
    final qtyCtrl = TextEditingController(text: item.quantity.toInt().toString());
    final unitCtrl = TextEditingController(text: item.unit);
    HapticFeedback.lightImpact();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20, right: 20, top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Edit Item', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: AppTheme.textPrimary)),
            const SizedBox(height: 16),
            // Name field
            const Text('Nama Item', style: TextStyle(color: AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              controller: nameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Nama material'),
            ),
            const SizedBox(height: 12),
            // Qty + Unit row
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Jumlah', style: TextStyle(color: AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number, // integer only
                        decoration: const InputDecoration(hintText: '1'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Satuan', style: TextStyle(color: AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: unitCtrl,
                        decoration: const InputDecoration(hintText: 'pcs'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  final newName = nameCtrl.text.trim();
                  final qty = int.tryParse(qtyCtrl.text) ?? 1;
                  final unit = unitCtrl.text.trim().isEmpty ? 'pcs' : unitCtrl.text.trim();
                  if (newName.isEmpty || qty <= 0) return;
                  await AppDatabase.instance.updateProjectItem(
                    item.id, newName, unit, qty.toDouble(),
                  );
                  HapticFeedback.heavyImpact();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Simpan Perubahan', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Widgets ──────────────────────────────────────────────────────────────────

class _SummaryBar extends StatelessWidget {
  final List<ProjectItem> items;
  const _SummaryBar({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.surfaceCard,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          _Stat(label: 'Total Item', value: '${items.length}', color: AppTheme.accent),
          const SizedBox(width: 24),
          _Stat(
            label: 'Matched AI',
            value: '${items.where((i) => i.masterItemId != null).length}',
            color: AppTheme.accentGreen,
          ),
          const SizedBox(width: 24),
          _Stat(
            label: 'Custom',
            value: '${items.where((i) => i.masterItemId == null).length}',
            color: AppTheme.accentOrange,
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  final Color color;
  const _Stat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 18)),
        Text(label, style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
      ],
    );
  }
}

class _ItemTile extends StatelessWidget {
  final ProjectItem item;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  const _ItemTile({required this.item, required this.onDelete, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final matched = item.masterItemId != null;
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppTheme.accentRed.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: AppTheme.accentRed),
      ),
      onDismissed: (_) => onDelete(),
      child: GestureDetector(
        onTap: onEdit,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: (matched ? AppTheme.accentGreen : AppTheme.accentOrange).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  matched ? Icons.check_circle_rounded : Icons.edit_note_rounded,
                  color: matched ? AppTheme.accentGreen : AppTheme.accentOrange,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.rawName,
                        style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary, fontSize: 14)),
                    Row(
                      children: [
                        Text('${item.quantity.toInt()} ${item.unit}',
                            style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                        if (matched) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.accentGreen.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text('AI matched', style: TextStyle(color: AppTheme.accentGreen, fontSize: 10, fontWeight: FontWeight.w600)),
                          ),
                        ] else ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.accentOrange.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text('custom', style: TextStyle(color: AppTheme.accentOrange, fontSize: 10, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.edit_rounded, color: AppTheme.textMuted, size: 14),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyProjectState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyProjectState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.add_box_outlined, color: AppTheme.accent, size: 36),
            ),
            const SizedBox(height: 16),
            const Text('Proyek masih kosong',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: AppTheme.textPrimary)),
            const SizedBox(height: 8),
            const Text(
              'Tambahkan item ke proyek ini.\nBisa item apapun — AI akan bantu mengelompokkan saat konsolidasi.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textMuted, height: 1.5),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah Item Pertama'),
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
            ),
          ],
        ),
      ),
    );
  }
}
