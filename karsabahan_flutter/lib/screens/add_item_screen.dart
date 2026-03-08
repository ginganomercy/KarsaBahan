import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:drift/drift.dart' show Value;
import '../data/database.dart';
import '../services/ai_resolver.dart';
import '../theme/app_theme.dart';

/// Add any material to a project — AI suggests canonical name from catalog,
/// but user can ALWAYS add their own custom name (no catalog required).
class AddItemScreen extends StatefulWidget {
  final int projectId;
  const AddItemScreen({super.key, required this.projectId});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final _nameCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _unitCtrl = TextEditingController(text: 'pcs');
  final _focusNode = FocusNode();

  String _domain = 'Elektronika';
  bool _isResolving = false;
  ResolvedMatch? _aiMatch;
  bool _searchDone = false;
  bool _useAiMatch = true; // user can flip to "add as custom"

  static const _domains = ['Elektronika', 'Mekanik', 'Kimia'];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _qtyCtrl.dispose();
    _unitCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _tryAiResolve() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() { _isResolving = true; _searchDone = false; _aiMatch = null; });
    _focusNode.unfocus();

    final result = await AIResolver.findBestMatch(
      _nameCtrl.text.trim(),
      domain: _domain,
    );

    if (mounted) {
      setState(() {
        _aiMatch = result;
        _isResolving = false;
        _searchDone = true;
        _useAiMatch = result != null; // default: use AI match if found
        // Pre-fill unit from catalog if found
        if (result != null) {
          _unitCtrl.text = result.item.unit;
        }
      });
    }
  }

  Future<void> _addItem() async {
    final rawName = _nameCtrl.text.trim();
    if (rawName.isEmpty) return;
    final qty = int.tryParse(_qtyCtrl.text) ?? 1;
    final unit = _unitCtrl.text.trim().isEmpty ? 'pcs' : _unitCtrl.text.trim();

    // If AI found a match AND user wants to use it → link masterItemId
    final masterItemId = (_aiMatch != null && _useAiMatch)
        ? _aiMatch!.item.id
        : null;

    // rawName used for display; canonical name only stored in masterItemId link
    await AppDatabase.instance.insertProjectItem(
      ProjectItemsCompanion.insert(
        projectId: widget.projectId,
        rawName: rawName,
        masterItemId: Value(masterItemId),
        unit: Value(unit),
        quantity: Value(qty.toDouble()),
      ),
    );

    HapticFeedback.heavyImpact();
    if (mounted) Navigator.pop(context);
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
        title: const Text('Tambah Material', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppTheme.border),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.accent.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded, color: AppTheme.accent, size: 18),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Tulis nama apapun — AI bantu kenali. Jika tidak ditemukan, tetap bisa ditambahkan.',
                      style: TextStyle(color: AppTheme.accent, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Domain selector
            const _Label('Domain (opsional)'),
            const SizedBox(height: 8),
            Row(
              children: _domains.map((d) {
                final selected = d == _domain;
                final color = AppTheme.domainColor(d);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() { _domain = d; _aiMatch = null; _searchDone = false; });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? color.withValues(alpha: 0.1) : AppTheme.surfaceCard,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: selected ? color : AppTheme.border, width: selected ? 1.5 : 1),
                      ),
                      child: Text(d, style: TextStyle(
                        color: selected ? color : AppTheme.textMuted,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                        fontSize: 13,
                      )),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Material name
            const _Label('Nama Material *'),
            const SizedBox(height: 8),
            TextField(
              controller: _nameCtrl,
              focusNode: _focusNode,
              textCapitalization: TextCapitalization.words,
              onSubmitted: (_) => _tryAiResolve(),
              decoration: InputDecoration(
                hintText: 'cth: Orange Pi Zero, baut M3, NaOH...',
                suffixIcon: _isResolving
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accent)))
                    : IconButton(
                        icon: const Icon(Icons.auto_awesome_rounded, color: AppTheme.accent),
                        tooltip: 'Cari dengan AI',
                        onPressed: _tryAiResolve,
                      ),
              ),
            ),
            const SizedBox(height: 8),

            // AI search button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isResolving ? null : _tryAiResolve,
                icon: const Icon(Icons.search_rounded, size: 18),
                label: Text(_isResolving ? 'Mencari...' : 'Cari di Katalog AI'),
              ),
            ),
            const SizedBox(height: 16),

            // AI result
            if (_searchDone) _buildAiResult(),

            const SizedBox(height: 20),

            // Quantity + Unit row
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Label('Jumlah *'),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(hintText: '1'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Label('Satuan'),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _unitCtrl,
                        decoration: const InputDecoration(hintText: 'pcs'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Add button
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _nameCtrl.text.trim().isNotEmpty ? _addItem : null,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Tambahkan ke Proyek'),
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAiResult() {
    if (_aiMatch == null) {
      return Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.accentOrange.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.accentOrange.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: AppTheme.accentOrange, size: 20),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tidak ada di katalog', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.accentOrange)),
                      SizedBox(height: 2),
                      Text('"${_nameCtrl.text.trim()}" akan ditambahkan sebagai item custom. Tetap bisa dikonsolidasi via nama.',
                          style: TextStyle(fontSize: 12, color: AppTheme.textMuted, height: 1.4)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      );
    }

    final item = _aiMatch!.item;
    final color = AppTheme.domainColor(item.domain);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.accentGreen.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.accentGreen.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: AppTheme.accentGreen, size: 18),
                  const SizedBox(width: 6),
                  const Text('AI Match Ditemukan', style: TextStyle(color: AppTheme.accentGreen, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  _Badge(label: _aiMatch!.scoreLabel, color: AppTheme.accentGreen),
                  const SizedBox(width: 4),
                  _Badge(label: _aiMatch!.methodLabel, color: AppTheme.accent),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(AppTheme.domainIcon(item.domain), color: color, size: 16),
                  const SizedBox(width: 6),
                  Text(item.domain, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 4),
              Text(item.canonicalName,
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary, fontSize: 15)),
              Text('Satuan: ${item.unit}', style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
              const SizedBox(height: 12),
              // Toggle: use AI match or add as custom
              Row(
                children: [
                  Switch(
                    value: _useAiMatch,
                    activeColor: AppTheme.accentGreen,
                    onChanged: (v) => setState(() => _useAiMatch = v),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _useAiMatch
                          ? 'Gunakan nama katalog untuk dedup BOM'
                          : 'Simpan sebagai custom (nama persis yang diketik)',
                      style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.5));
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
    );
  }
}
