import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/database.dart';
import '../services/jaro_winkler.dart';
import '../theme/app_theme.dart';

/// Merge 2+ projects into a unified BOM.
///
/// Deduplication strategy (in priority order):
///   1. Same masterItemId → definitely same item → sum quantities
///   2. Both custom (masterItemId null) + JW(rawName) ≥ 0.88 → likely same → sum
///   3. Otherwise → separate line items
class ConsolidationScreen extends StatefulWidget {
  final Project initialProject;
  final List<Project> allProjects;

  const ConsolidationScreen({
    super.key,
    required this.initialProject,
    required this.allProjects,
  });

  @override
  State<ConsolidationScreen> createState() => _ConsolidationScreenState();
}

class _ConsolidationScreenState extends State<ConsolidationScreen> {
  late final Set<int> _selected;
  List<_ConsolidatedLine>? _result;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    // Pre-select the project we came from
    _selected = {widget.initialProject.id};
  }

  Future<void> _consolidate() async {
    if (_selected.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih minimal 2 proyek untuk digabung')),
      );
      return;
    }

    setState(() { _isProcessing = true; _result = null; });
    HapticFeedback.mediumImpact();

    // Collect all items from selected projects
    final allItems = <ProjectItem>[];
    for (final id in _selected) {
      final items = await AppDatabase.instance.getProjectItems(id);
      allItems.addAll(items);
    }

    // ── Deduplication ────────────────────────────────────────────────────────

    // Map: groupKey → ConsolidatedLine
    final Map<String, _ConsolidatedLine> merged = {};

    for (final item in allItems) {
      String? groupKey;

      // Priority 1: catalog match (masterItemId)
      if (item.masterItemId != null) {
        groupKey = 'catalog_${item.masterItemId}';
      } else {
        // Priority 2: JW similarity against existing custom groups
        for (final existingKey in merged.keys) {
          if (existingKey.startsWith('catalog_')) continue;
          final existingName = merged[existingKey]!.displayName;
          final score = JaroWinkler.jaroWinkler(
            JaroWinkler.normalize(item.rawName),
            JaroWinkler.normalize(existingName),
          );
          if (score >= 0.88) {
            groupKey = existingKey;
            break;
          }
        }
        // Priority 3: new custom group
        groupKey ??= 'custom_${item.rawName.toLowerCase()}';
      }

      if (merged.containsKey(groupKey)) {
        merged[groupKey]!.quantity += item.quantity;
        merged[groupKey]!.sources.add(item.rawName);
      } else {
        // Find canonical display name from catalog if matched
        String displayName = item.rawName;
        if (item.masterItemId != null) {
          final catalogItems = await AppDatabase.instance.getAllMasterItems();
          final catalog = catalogItems.where((m) => m.id == item.masterItemId).firstOrNull;
          if (catalog != null) displayName = catalog.canonicalName;
        }
        merged[groupKey] = _ConsolidatedLine(
          displayName: displayName,
          unit: item.unit,
          quantity: item.quantity,
          isCatalogMatched: item.masterItemId != null,
          sources: {item.rawName},
        );
      }
    }

    if (mounted) {
      setState(() {
        _result = merged.values.toList()
          ..sort((a, b) => a.displayName.compareTo(b.displayName));
        _isProcessing = false;
      });
      HapticFeedback.heavyImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, size: 20),
          onPressed: () { HapticFeedback.lightImpact(); Navigator.pop(context); },
        ),
        title: const Text('Konsolidasi BOM',
            style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.border),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.accent.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.accent.withValues(alpha: 0.2)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.merge_type_rounded, color: AppTheme.accent, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Pilih 2+ proyek → AI gabungkan BOM, duplikat dijumlah otomatis.',
                            style: TextStyle(color: AppTheme.accent, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('PILIH PROYEK',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),

          // Project checkboxes
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, i) {
                final p = widget.allProjects[i];
                final selected = _selected.contains(p.id);
                return CheckboxListTile(
                  value: selected,
                  activeColor: AppTheme.accent,
                  title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary)),
                  subtitle: Text(
                    p.id == widget.initialProject.id ? 'Proyek saat ini' : '',
                    style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                  ),
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      if (v == true) {
                        _selected.add(p.id);
                      } else {
                        _selected.remove(p.id);
                      }
                      _result = null;
                    });
                  },
                );
              },
              childCount: widget.allProjects.length,
            ),
          ),

          // Merge button
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isProcessing ? null : _consolidate,
                      icon: _isProcessing
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.merge_type_rounded),
                      label: Text(
                        _isProcessing ? 'Memproses...' : 'Gabungkan ${_selected.length} Proyek',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    ),
                  ),

                  // Result
                  if (_result != null) ...[
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Text('HASIL BOM GABUNGAN',
                            style: TextStyle(color: AppTheme.textMuted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.accent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text('${_result!.length} baris unik',
                              style: const TextStyle(color: AppTheme.accent, fontSize: 11, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ..._result!.map((line) => _ConsolidatedTile(line: line)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Data model ───────────────────────────────────────────────────────────────

class _ConsolidatedLine {
  String displayName;
  String unit;
  double quantity;
  bool isCatalogMatched;
  Set<String> sources;

  _ConsolidatedLine({
    required this.displayName,
    required this.unit,
    required this.quantity,
    required this.isCatalogMatched,
    required this.sources,
  });
}

// ─── Widgets ──────────────────────────────────────────────────────────────────

class _ConsolidatedTile extends StatelessWidget {
  final _ConsolidatedLine line;
  const _ConsolidatedTile({required this.line});

  @override
  Widget build(BuildContext context) {
    final dedupedSources = line.sources.toSet();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (line.isCatalogMatched ? AppTheme.accentGreen : AppTheme.accentOrange).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              line.isCatalogMatched ? Icons.check_circle_outline_rounded : Icons.edit_note_rounded,
              color: line.isCatalogMatched ? AppTheme.accentGreen : AppTheme.accentOrange,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary, fontSize: 14)),
                if (dedupedSources.length > 1)
                  Text('Dari: ${dedupedSources.join(', ')}',
                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${line.quantity % 1 == 0 ? line.quantity.toInt() : line.quantity}',
                style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.textPrimary, fontSize: 18),
              ),
              Text(line.unit, style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}
