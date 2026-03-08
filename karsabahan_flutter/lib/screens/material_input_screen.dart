import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../services/ai_resolver.dart';
import '../data/database.dart';

/// AI-powered material name resolver with real-time matching feedback
class MaterialInputScreen extends StatefulWidget {
  final String defaultDomain;
  const MaterialInputScreen({super.key, this.defaultDomain = 'Elektronika'});

  @override
  State<MaterialInputScreen> createState() => _MaterialInputScreenState();
}

class _MaterialInputScreenState extends State<MaterialInputScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  late String _selectedDomain;
  ResolvedMatch? _result;
  bool _isResolving = false;
  bool _searched = false;

  static const _domains = ['Elektronika', 'Mekanik', 'Kimia'];

  @override
  void initState() {
    super.initState();
    _selectedDomain = widget.defaultDomain;
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _resolve() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty) return;

    HapticFeedback.mediumImpact();
    setState(() { _isResolving = true; _searched = true; });
    _focusNode.unfocus();

    try {
      final match = await AIResolver.findBestMatch(
        text,
        domain: _selectedDomain,
      );
      if (mounted) setState(() { _result = match; _isResolving = false; });
      if (match != null) {
        HapticFeedback.heavyImpact();
      }
    } catch (e) {
      if (mounted) setState(() { _result = null; _isResolving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceCard,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: AppTheme.textPrimary, size: 20),
          onPressed: () { HapticFeedback.lightImpact(); Navigator.pop(context); },
        ),
        title: const Text(
          'Input Material',
          style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 18),
        ),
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
            // Domain selector
            const Text('Domain', style: TextStyle(color: AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
            const SizedBox(height: 8),
            Row(
              children: _domains.map((d) {
                final selected = d == _selectedDomain;
                final color = AppTheme.domainColor(d);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() { _selectedDomain = d; _result = null; _searched = false; });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? color.withValues(alpha: 0.15) : AppTheme.surfaceCard,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: selected ? color : AppTheme.border, width: selected ? 1.5 : 1),
                      ),
                      child: Text(
                        d,
                        style: TextStyle(
                          color: selected ? color : AppTheme.textMuted,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Input field
            const Text('Nama Material', style: TextStyle(color: AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
            const SizedBox(height: 8),
            TextField(
              controller: _inputCtrl,
              focusNode: _focusNode,
              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 15),
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _resolve(),
              decoration: InputDecoration(
                hintText: 'cth: resistor 10k, baut m3, naoh...',
                suffixIcon: _isResolving
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accent)),
                      )
                    : IconButton(
                        icon: const Icon(Icons.search_rounded, color: AppTheme.accent),
                        onPressed: _resolve,
                      ),
              ),
            ),
            const SizedBox(height: 12),

            // Resolve button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isResolving ? null : _resolve,
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: Text(_isResolving ? 'Menganalisis...' : 'Resolusi AI'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Result
            if (_searched && !_isResolving) _buildResult(),
          ],
        ),
      ),
    );
  }

  Widget _buildResult() {
    if (_result == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.accentRed.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.search_off_rounded, color: AppTheme.accentRed, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tidak Ditemukan', style: TextStyle(color: AppTheme.accentRed, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text('Coba nama lain atau domain yang berbeda.', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final item = _result!.item;
    final color = AppTheme.domainColor(item.domain);
    final isAI = _result!.method == MatchMethod.tflite;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('HASIL RESOLUSI', style: TextStyle(color: AppTheme.textMuted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surfaceCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(AppTheme.domainIcon(item.domain), color: color, size: 20),
                  const SizedBox(width: 8),
                  Text(item.domain, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13)),
                  const Spacer(),
                  // Method badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: (isAI ? AppTheme.accent : AppTheme.accentOrange).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(isAI ? Icons.smart_toy_rounded : Icons.text_fields_rounded,
                            size: 12, color: isAI ? AppTheme.accent : AppTheme.accentOrange),
                        const SizedBox(width: 4),
                        Text(_result!.methodLabel,
                            style: TextStyle(
                              color: isAI ? AppTheme.accent : AppTheme.accentOrange,
                              fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Score badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.accentGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(_result!.scoreLabel,
                        style: const TextStyle(color: AppTheme.accentGreen, fontSize: 11, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(color: AppTheme.border, height: 1),
              const SizedBox(height: 12),
              Text(item.canonicalName,
                  style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w700, fontSize: 18)),
              const SizedBox(height: 4),
              Text('Satuan: ${item.unit}',
                  style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
              const SizedBox(height: 16),
              // Accept button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.heavyImpact();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('✓ "${item.canonicalName}" ditambahkan ke BOM'),
                        backgroundColor: AppTheme.accentGreen,
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Tambah ke BOM'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: color,
                    side: BorderSide(color: color),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
