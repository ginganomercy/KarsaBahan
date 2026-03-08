import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'database.g.dart';

// ─── Tables ───────────────────────────────────────────────────────────────────

class Projects extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class MasterItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get domain => text()(); // 'Elektronika' | 'Mekanik' | 'Kimia'
  TextColumn get canonicalName => text()();
  TextColumn get unit => text()();
  TextColumn get aliasesJson => text().withDefault(const Constant('[]'))();
  TextColumn get embeddingJson => text().nullable()();
}

/// A single BOM line item belonging to a project.
///
/// [rawName]      — exactly what the user typed (source of truth for display)
/// [masterItemId] — null for custom items; non-null when AI matched to catalog
///                  Used as the deduplication key during consolidation.
/// [unit]         — copy of the unit at entry time (survives catalog changes)
/// [quantity]     — quantity in this project
class ProjectItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get projectId => integer().references(Projects, #id)();
  TextColumn get rawName => text()();
  IntColumn get masterItemId => integer().nullable()();  // null = custom item
  TextColumn get unit => text().withDefault(const Constant('pcs'))();
  RealColumn get quantity => real().withDefault(const Constant(1.0))();
  TextColumn get note => text().withDefault(const Constant(''))();
}

// ─── Database ─────────────────────────────────────────────────────────────────

@DriftDatabase(tables: [Projects, MasterItems, ProjectItems])
class AppDatabase extends _$AppDatabase {
  AppDatabase._() : super(_openConnection());
  static final AppDatabase instance = AppDatabase._();

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // v1 → v2: ProjectItems gains rawName + unit + nullable masterItemId
            // Simplest: drop & recreate table (dev-only, no production data yet)
            await m.drop(projectItems);
            await m.createTable(projectItems);
          }
        },
      );

  // ── Projects ───────────────────────────────────────────────────────────────

  Stream<List<Project>> watchAllProjects() =>
      (select(projects)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();

  Future<List<Project>> getAllProjects() =>
      (select(projects)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).get();

  Future<int> insertProject(ProjectsCompanion project) =>
      into(projects).insert(project);

  Future<void> deleteProject(int id) async {
    await (delete(projectItems)..where((t) => t.projectId.equals(id))).go();
    await (delete(projects)..where((t) => t.id.equals(id))).go();
  }

  Future<void> updateProjectName(int id, String name) async {
    await (update(projects)..where((t) => t.id.equals(id)))
        .write(ProjectsCompanion(name: Value(name)));
  }

  // ── Project Items ──────────────────────────────────────────────────────────

  Stream<List<ProjectItem>> watchProjectItems(int projectId) =>
      (select(projectItems)
            ..where((t) => t.projectId.equals(projectId))
            ..orderBy([(t) => OrderingTerm.asc(t.rawName)]))
          .watch();

  Future<List<ProjectItem>> getProjectItems(int projectId) =>
      (select(projectItems)..where((t) => t.projectId.equals(projectId))).get();

  Future<int> insertProjectItem(ProjectItemsCompanion item) =>
      into(projectItems).insert(item);

  Future<void> deleteProjectItem(int id) =>
      (delete(projectItems)..where((t) => t.id.equals(id))).go();

  Future<void> updateProjectItemQty(int id, double qty) async {
    await (update(projectItems)..where((t) => t.id.equals(id)))
        .write(ProjectItemsCompanion(quantity: Value(qty)));
  }

  Future<void> updateProjectItem(int id, String rawName, String unit, double qty) async {
    await (update(projectItems)..where((t) => t.id.equals(id))).write(
      ProjectItemsCompanion(
        rawName: Value(rawName),
        unit: Value(unit),
        quantity: Value(qty),
      ),
    );
  }

  // ── Master Items ───────────────────────────────────────────────────────────

  Future<List<MasterItem>> getAllMasterItems({String? domain}) {
    if (domain != null) {
      return (select(masterItems)..where((t) => t.domain.equals(domain))).get();
    }
    return select(masterItems).get();
  }

  Stream<List<MasterItem>> watchMasterItemsByDomain(String domain) =>
      (select(masterItems)
            ..where((t) => t.domain.equals(domain))
            ..orderBy([(t) => OrderingTerm.asc(t.canonicalName)]))
          .watch();

  Future<int> masterItemCount() async {
    final count = masterItems.id.count();
    final query = selectOnly(masterItems)..addColumns([count]);
    final result = await query.getSingle();
    return result.read(count) ?? 0;
  }
}

// ─── Connection ────────────────────────────────────────────────────────────────

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'karsabahan_v1.db'));
    return NativeDatabase.createInBackground(file);
  });
}
