import 'dart:convert';
import 'package:drift/drift.dart' show Value;
import '../data/database.dart';
import 'tokenizer.dart';
import 'tflite_service.dart';
import 'jaro_winkler.dart';

/// Tiered AI resolution strategy:
///   1. [CACHE]    In-memory embedding cache → O(1)
///   2. [DB]       DB-stored embedding (pre-computed) → load once
///   3. [TFLITE]   Cosine similarity ≥ 0.82 → match
///   4. [JAROWINK] Jaro-Winkler ≥ 0.82 → fallback match
///   5. [NONE]     No match found
class AIResolver {
  static const double _cosineThreshold = TFLiteService.cosineThreshold;
  static const double _jwThreshold = JaroWinkler.threshold;

  // In-memory embedding cache: masterItem.id → embedding
  static final Map<int, List<double>> _embCache = {};

  static void clearCache() => _embCache.clear();

  /// Find best-matching MasterItem for [inputText].
  ///
  /// [domain] — optional filter (faster + more accurate with domain hint)
  /// [candidates] — pre-fetched list (pass when doing batch resolve for perf)
  static Future<ResolvedMatch?> findBestMatch(
    String inputText, {
    String? domain,
    List<MasterItem>? candidates,
  }) async {
    final db = AppDatabase.instance;
    final items = candidates ?? await db.getAllMasterItems(domain: domain);

    if (items.isEmpty) return null;

    final useAI = TFLiteService.isReady && Tokenizer.isReady;
    List<double>? queryEmbedding;

    if (useAI) {
      final tokens = Tokenizer.tokenize(inputText, domain: domain ?? 'Elektronika');
      queryEmbedding = TFLiteService.getEmbedding(tokens);
    }

    // ── AI path ────────────────────────────────────────────────────────────
    if (queryEmbedding != null) {
      double bestScore = -1;
      MasterItem? bestItem;

      for (final item in items) {
        final emb = await _getOrComputeEmbedding(item);
        if (emb == null) continue;

        final score = TFLiteService.cosineSimilarity(queryEmbedding, emb);
        if (score > bestScore) {
          bestScore = score;
          bestItem = item;
        }
      }

      if (bestItem != null && bestScore >= _cosineThreshold) {
        return ResolvedMatch(
          item: bestItem,
          score: bestScore,
          method: MatchMethod.tflite,
        );
      }
    }

    // ── Jaro-Winkler fallback ───────────────────────────────────────────────
    double bestJW = 0;
    MasterItem? bestJWItem;

    for (final item in items) {
      final aliases = _parseAliases(item.aliasesJson);
      final score = JaroWinkler.bestScore(inputText, [item.canonicalName, ...aliases]);
      if (score > bestJW) {
        bestJW = score;
        bestJWItem = item;
      }
    }

    if (bestJWItem != null && bestJW >= _jwThreshold) {
      return ResolvedMatch(
        item: bestJWItem,
        score: bestJW,
        method: MatchMethod.jaroWinkler,
      );
    }

    return null;
  }

  /// Batch resolve — pre-fetches candidates once for O(N) instead of O(N²).
  static Future<List<ResolvedMatch?>> batchResolve(
    List<String> inputs, {
    String? domain,
  }) async {
    final db = AppDatabase.instance;
    final allItems = await db.getAllMasterItems(domain: domain);

    return Future.wait(
      inputs.map((input) => findBestMatch(input, domain: domain, candidates: allItems)),
    );
  }

  // ── Internals ─────────────────────────────────────────────────────────────

  static Future<List<double>?> _getOrComputeEmbedding(MasterItem item) async {
    // 1. Memory cache
    if (_embCache.containsKey(item.id)) return _embCache[item.id];

    // 2. DB-stored embedding
    final storedJson = item.embeddingJson;
    if (storedJson != null && storedJson.isNotEmpty) {
      try {
        final stored = (jsonDecode(storedJson) as List).cast<num>().map((e) => e.toDouble()).toList();
        _embCache[item.id] = stored;
        return stored;
      } catch (_) {}
    }

    // 3. Compute via TFLite + persist to DB
    if (!TFLiteService.isReady) return null;
    final tokens = Tokenizer.tokenize(item.canonicalName, domain: item.domain);
    final embedding = TFLiteService.getEmbedding(tokens);
    if (embedding == null) return null;

    // Persist for future app sessions
    final db = AppDatabase.instance;
    await db.update(db.masterItems).replace(
      item.copyWith(embeddingJson: Value(jsonEncode(embedding))),
    );

    _embCache[item.id] = embedding;
    return embedding;
  }

  static List<String> _parseAliases(String json) {
    try {
      return (jsonDecode(json) as List).cast<String>();
    } catch (_) {
      return [];
    }
  }
}

// ─── Result Types ─────────────────────────────────────────────────────────────

enum MatchMethod { tflite, jaroWinkler }

class ResolvedMatch {
  final MasterItem item;
  final double score;
  final MatchMethod method;

  const ResolvedMatch({
    required this.item,
    required this.score,
    required this.method,
  });

  String get methodLabel => method == MatchMethod.tflite ? 'AI' : 'JW';
  String get scoreLabel => '${(score * 100).toStringAsFixed(1)}%';
}
