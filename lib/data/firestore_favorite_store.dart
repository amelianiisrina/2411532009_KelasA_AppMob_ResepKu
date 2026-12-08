import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:resepku/data/favorite_database.dart';
import 'package:resepku/models/favorite.dart';
import 'package:resepku/models/recipe.dart';

/// Implementasi FavoriteStore menggunakan Cloud Firestore.
class FirestoreFavoriteStore implements FavoriteStore {
  FirestoreFavoriteStore({
    required this.uid,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final String uid;
  final FirebaseFirestore _firestore;

  /// Mengakses koleksi favorit milik pengguna yang sedang aktif.
  CollectionReference<Map<String, dynamic>> get _favoritesCollection {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('favorites');
  }

  @override
  Future<List<Favorite>> getAll() async {
    final snapshot = await _favoritesCollection
        .orderBy('saved_at', descending: true)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();

      return Favorite(
        recipe: Recipe.fromJson(
          Map<String, dynamic>.from(data['recipe'] as Map),
        ),
        note: data['note'] as String? ?? '',
        cookedCount: data['cooked_count'] as int? ?? 0,
        savedAt: (data['saved_at'] as Timestamp).toDate(),
      );
    }).toList();
  }

  @override
  Future<void> insert(Favorite favorite) async {
    await _favoritesCollection
        .doc(favorite.recipe.id.toString())
        .set({
          'recipe': favorite.recipe.toJson(),
          'note': favorite.note,
          'cooked_count': favorite.cookedCount,
          'saved_at': Timestamp.fromDate(favorite.savedAt),
        });
  }

  @override
  Future<void> delete(int id) async {
    await _favoritesCollection.doc(id.toString()).delete();
  }

  @override
  Future<void> updateNote(int id, String note) async {
    await _favoritesCollection.doc(id.toString()).update({
      'note': note,
    });
  }

  @override
  Future<void> incrementCooked(int id) async {
    await _favoritesCollection.doc(id.toString()).update({
      'cooked_count': FieldValue.increment(1),
    });
  }

  @override
  Future<void> deleteAll() async {
    final snapshot = await _favoritesCollection.get();

    // Firestore membatasi maksimal 500 operasi dalam satu batch.
    for (var i = 0; i < snapshot.docs.length; i += 500) {
      final batch = _firestore.batch();
      final chunk = snapshot.docs.skip(i).take(500);

      for (final doc in chunk) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    }
  }
}