# Changelog

All notable changes to KarsaBahan will be documented in this file.

Format: [Keep a Changelog](https://keepachangelog.com/)  
Versioning: [Semantic Versioning](https://semver.org/)

---

## [Unreleased]

## [1.0.0] — 2026-03-07

### Added — Sprint 0: AI Forge
- Python ML environment (`ml/requirements.txt`, `ml/.gitignore`, folder structure)
- 70-entry seed dataset `ml/data/karsabahan_training_data.csv` (Elektronika, Mekanik, Kimia domains)
- Siamese network training script with contrastive loss (`train_model.py`)
  - 50 epochs, margin=0.8, domain prefixes (`elec_`, `mek_`, `kim_`) for cross-domain discrimination
  - Custom `L2Normalize` layer (serializable, replaces Lambda)
- TFLite export script (`export_tflite.py`) — dynamic-range quantization, split model (tokenizer client-side)
- Inference smoke test (`test_inference.py`) — all 6 test cases pass
- Exported model: `karsabahan_semantic.tflite` (0.161 MB), `vocab.json` (318 tokens)
- Expo `KarsaBahan/` React Native project initialized with `expo-dev-client`
- TFLite + vocab assets bundled into Android app

### Added — Sprint 1: Data Bedrock
- WatermelonDB schema: `projects`, `master_items`, `project_items` tables (`schema.ts`)
- SQLiteAdapter with JSI=true for 3–5× faster read performance (`database/index.ts`)
- Reactive model classes: `Project`, `MasterItem` (with `prefixedName`, `aliases`), `ProjectItem`
- Database seeder: 70 master items, AsyncStorage guard (runs once on first install) (`seed.ts`)
- SAF backup service: export via share sheet, import via document picker (`BackupService.ts`)
- Babel config with WatermelonDB decorator support (`@babel/plugin-proposal-decorators`)

### Added — Sprint 2: Intelligence Bridge
- `TFLiteLoader.ts` — JSI singleton, `getEmbedding()`, `cosineSimilarity()`
- `Tokenizer.ts` — JS tokenizer mirroring Python pipeline (domain prefix → vocab lookup → `Int32Array[16]`)
- `AIResolver.ts` — tiered matching: DB cache → TFLite cosine ≥ 0.82 → Jaro-Winkler fallback ≥ 0.82; `batchResolve()`, `clearEmbeddingCache()`
- `JaroWinkler.ts` — pure TypeScript, zero deps, `bestJWScore()`, `normalizeText()`
- `tsconfig.json` with `resolveJsonModule`, path aliases (`@db`, `@services`, `@screens`)

### Added — Sprint 3: Product Surface
- `DashboardScreen` — reactive project list (WatermelonDB Observable), create project modal, AI status badge
- `MaterialInputScreen` — multiline BOM input → AI batch resolve → animated result rows with match/score/method badges → save as ProjectItems
- `ConsolidationScreen` — grouped BOM by domain (SectionList), domain filter chips, quantity aggregation, Export button
- Components: `KBCard` (spring animation), `KBButton` (primary/ghost/danger), `KBInput` (focus glow), `KBBadge` (domain pills)
- React Navigation stack: Dashboard → MaterialInput → Consolidation

### Added — Sprint 4: Ship It
- GitHub Actions CI (`android-release.yml`): Node 20 + Java 17 + Python ML pipeline → signed AAB on push to `main` / `v*` tags
- Root `README.md`, `CHANGELOG.md`, `ml/README.md`
- `react-native-reanimated/plugin` added to `babel.config.js`

---

[Unreleased]: https://github.com/karsabahan/karsabahan/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/karsabahan/karsabahan/releases/tag/v1.0.0
