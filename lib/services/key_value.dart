import '../data/database.dart';

/// app_state 键值表的读写封装（同步读取用 Future，响应式用 watchAll）。
class KeyValueStore {
  final AppDatabase db;

  KeyValueStore(this.db);

  Future<String?> get(String key) async {
    final row = await (db.select(db.appStates)..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> set(String key, String value) async {
    final existing = await (db.select(db.appStates)..where((t) => t.key.equals(key))).getSingleOrNull();
    if (existing != null && existing.value == value) return;
    await db.into(db.appStates).insertOnConflictUpdate(
          AppStateRow(key: key, value: value, updatedAt: DateTime.now()),
        );
  }

  Future<void> setBool(String key, bool value) => set(key, value ? '1' : '0');

  Future<bool> getBool(String key, {bool fallback = false}) async {
    final v = await get(key);
    if (v == null) return fallback;
    return v == '1' || v == 'true';
  }

  Future<void> remove(String key) async {
    await (db.delete(db.appStates)..where((t) => t.key.equals(key))).go();
  }

  Future<Map<String, String>> getAll() async {
    final rows = await db.select(db.appStates).get();
    return {for (final r in rows) r.key: r.value};
  }

  Stream<Map<String, String>> watchAll() {
    return db.select(db.appStates).watch().map((rows) => {for (final r in rows) r.key: r.value});
  }
}