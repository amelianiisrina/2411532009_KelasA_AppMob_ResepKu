
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:resepku/models/recipe.dart';
import 'package:resepku/services/recipe_service.dart';

void main() {
  group('Recipe Model Test', () {
    test('Rating integer dikonversi menjadi double', () {
      final recipe = Recipe.fromJson({
        'id': 1,
        'name': 'Nasi Goreng',
        'rating': 5,
      });

      expect(recipe.rating, 5.0);
    });

    test('Field yang tidak tersedia menggunakan nilai default', () {
      final recipe = Recipe.fromJson({
        'id': 1,
        'name': 'Nasi Goreng',
      });

      expect(recipe.cuisine, '-');
      expect(recipe.difficulty, '-');
      expect(recipe.prepTimeMinutes, 0);
      expect(recipe.cookTimeMinutes, 0);
      expect(recipe.servings, 1);
      expect(recipe.caloriesPerServing, 0);
      expect(recipe.rating, 0.0);
      expect(recipe.image, '');
      expect(recipe.ingredients, isEmpty);
      expect(recipe.instructions, isEmpty);
    });
  });

  group('RecipeService Test', () {
    test('fetchRecipes berhasil mengambil daftar resep', () async {
      final client = MockClient((request) async {
        expect(request.url.path, '/recipes');
        expect(request.url.queryParameters['limit'], '50');

        return http.Response(
          jsonEncode({
            'recipes': [
              {
                'id': 1,
                'name': 'Nasi Goreng',
                'rating': 4.5,
              }
            ],
            'total': 1,
            'skip': 0,
            'limit': 50,
          }),
          200,
        );
      });

      final service = RecipeService(client: client);

      final recipes = await service.fetchRecipes();

      expect(recipes.length, 1);
      expect(recipes.first.name, 'Nasi Goreng');
      expect(recipes.first.rating, 4.5);

      service.close();
    });

    test('fetchRecipes melempar exception jika status 404', () async {
      final client = MockClient((request) async {
        return http.Response(
          jsonEncode({'message': 'Not Found'}),
          404,
        );
      });

      final service = RecipeService(client: client);

      expect(
        () => service.fetchRecipes(),
        throwsA(isA<RecipeServiceException>()),
      );

      service.close();
    });
  });
}
