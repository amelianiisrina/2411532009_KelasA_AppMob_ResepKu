// Unit test FavoriteDatabase dengan SQLite versi komputer (sqflite_common_ffi).

import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:resepku/data/favorite_database.dart';
import 'package:resepku/models/favorite.dart';
import 'package:resepku/models/recipe.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const rendang = Recipe(
  id: 1,
  name: 'Rendang',
  cuisine: 'Indonesian',
  difficulty: 'Hard',
  prepTimeMinutes: 30,
  cookTimeMinutes: 180,
  servings: 6,
  caloriesPerServing: 450,
  rating: 4.9,
  image: '',
  ingredients: ['Daging sapi', 'Santan', 'Cabai'],
  instructions: ['Tumis bumbu.', 'Masak dengan santan hingga kering.'],
);

const soto = Recipe(
  id: 2,
  name: 'Soto Padang',
  cuisine: 'Indonesian',
  difficulty: 'Medium',
  prepTimeMinutes: 20,
  cookTimeMinutes: 60,
  servings: 4,
  caloriesPerServing: 300,
  rating: 4.7,
  image: '',
  ingredients: ['Daging sapi', 'Bihun'],
);

final favRendang = Favorite(recipe: rendang, savedAt: DateTime(2026, 10, 1));
final favSoto = Favorite(recipe: soto, savedAt: DateTime(2026, 10, 2));

void main() {
  sqfliteFfiInit(); // SQLite versi komputer

  late FavoriteDatabase db;

  // Database di memori: setiap test mulai dari kosong
  setUp(() => db = FavoriteDatabase(
      factory: databaseFactoryFfi, path: inMemoryDatabasePath));
  tearDown(() => db.close());

  test('insert lalu getAll, yang terbaru di atas', () async {
    await db.insert(favRendang);
    await db.insert(favSoto);

    final all = await db.getAll();
    expect(all.map((f) => f.recipe.name), ['Soto Padang', 'Rendang']);
  });

  test('resep tersimpan utuh, termasuk bahan dan langkah', () async {
    await db.insert(favRendang);

    final saved = (await db.getAll()).single;
    expect(saved.recipe.ingredients, rendang.ingredients);
    expect(saved.recipe.instructions, hasLength(2));
    expect(saved.savedAt, DateTime(2026, 10, 1));
  });

  test('insert id yang sama mengganti baris lama', () async {
    await db.insert(favRendang);
    await db.insert(favRendang.copyWith(note: 'versi baru'));

    final all = await db.getAll();
    expect(all, hasLength(1));
    expect(all.single.note, 'versi baru');
  });

  test('updateNote dan delete', () async {
    await db.insert(favRendang);
    await db.updateNote(1, 'Kurangi santan');
    expect((await db.getAll()).first.note, 'Kurangi santan');

    await db.delete(1);
    expect(await db.getAll(), isEmpty);
  });

  test('incrementCooked menambah jumlah resep yang dimasak', () async {
    await db.insert(favRendang);

    await db.incrementCooked(1);
    await db.incrementCooked(1);

    final saved = (await db.getAll()).single;
    expect(saved.cookedCount, 2);
  });

  test('migrasi versi 2 ke 3 tidak menghapus data', () async {
    final dir = await Directory.systemTemp.createTemp('resepku_test');
    final path = p.join(dir.path, 'lama.db');

    // 1. Buat database versi 2, tanpa kolom cooked_count.
    final old = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) => db.execute(
          'CREATE TABLE favorites ('
          'id INTEGER PRIMARY KEY, '
          'name TEXT NOT NULL, '
          'data TEXT NOT NULL, '
          "note TEXT NOT NULL DEFAULT '', "
          'saved_at INTEGER NOT NULL'
          ')',
        ),
      ),
    );

    // 2. Masukkan data lama.
    await old.insert('favorites', {
      'id': 1,
      'name': 'Rendang',
      'data': jsonEncode(rendang.toJson()),
      'note': 'Kurangi santan',
      'saved_at': DateTime(2026, 10, 1).millisecondsSinceEpoch,
    });

    await old.close();

    // 3. Buka file database yang sama menggunakan versi 3.
    final upgraded = FavoriteDatabase(
      factory: databaseFactoryFfi,
      path: path,
    );

    final all = await upgraded.getAll();

    // 4. Pastikan data lama tetap ada.
    expect(all, hasLength(1));
    expect(all.single.recipe.name, 'Rendang');
    expect(all.single.note, 'Kurangi santan');

    // 5. Kolom baru otomatis memiliki nilai default 0.
    expect(all.single.cookedCount, 0);

    // 6. Pastikan kolom baru bisa diperbarui.
    await upgraded.incrementCooked(1);

    final updated = (await upgraded.getAll()).single;
    expect(updated.cookedCount, 1);
    expect(updated.note, 'Kurangi santan');

    await upgraded.close();
    await dir.delete(recursive: true);
  });
}