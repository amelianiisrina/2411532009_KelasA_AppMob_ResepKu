
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:resepku/models/recipe.dart';
import 'package:resepku/providers/favorite_provider.dart';
import 'package:resepku/services/recipe_service.dart';
import 'package:resepku/widgets/recipe_hero.dart';

class DetailPage extends StatefulWidget {
  const DetailPage({super.key, required this.recipe});

  final Recipe recipe;

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> 
  with SingleTickerProviderStateMixin {
  late int _servings;
  late final AnimationController _heartController;
  late final Animation<double> _heartAnimation;

  @override
  void initState() {
    super.initState();
    _servings = widget.recipe.servings;

    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _heartAnimation = Tween<double>(
      begin: 0,
      end: 1.2,
    ).animate(
      CurvedAnimation(
        parent: _heartController,
        curve: Curves.elasticOut,
      ),
    );
  }

  void _addServing() {
    setState(() => _servings++);
  }

  void _removeServing() {
    if (_servings > 1) {
      setState(() => _servings--);
    }
  }

  void _onDoubleTap() {
    final favoriteProvider = context.read<FavoriteProvider>();

    if (!favoriteProvider.isFavorite(widget.recipe)) {
      favoriteProvider.toggle(widget.recipe);
    }

    _heartController.forward(from: 0);
  }

  @override
  void dispose() {
    _heartController.dispose();
    super.dispose();
  }

  // Mengubah nama resep
  Future<void> _editRecipeName() async {
    final controller = TextEditingController(
      text: widget.recipe.name,
    );

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Ubah nama resep'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nama resep',
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.done,
            onSubmitted: (value) {
              Navigator.pop(dialogContext, value);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, controller.text);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (!mounted) {
      controller.dispose();
      return;
    }

    controller.dispose();

    if (newName == null || newName.trim().isEmpty) return;

    try {
      final updatedRecipe =
          await context.read<RecipeService>().updateRecipe(
                id: widget.recipe.id,
                name: newName.trim(),
              );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Nama resep berhasil diubah menjadi "${updatedRecipe.name}"',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah nama resep: $e'),
        ),
      );
    }
  }

  // Menghapus resep
  Future<void> _deleteRecipe() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus resep?'),
          content: Text(
            'Apakah kamu yakin ingin menghapus "${widget.recipe.name}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    if (confirm != true) return;

    try {
      final isDeleted =
          await context.read<RecipeService>().deleteRecipe(
                widget.recipe.id,
              );

      if (!mounted) return;

      if (isDeleted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Resep "${widget.recipe.name}" berhasil dihapus.',
            ),
          ),
        );

        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Resep gagal dihapus.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus resep: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final totalCalories = recipe.caloriesPerServing * _servings;

    final isFavorite =
        context.watch<FavoriteProvider>().isFavorite(recipe);

    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Header foto resep
          SliverAppBar(
            pinned: true,
            expandedHeight: 260,
            title: Text(recipe.name),
            actions: [
              // Tombol favorit
              IconButton(
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                ),
                onPressed: () {
                  context.read<FavoriteProvider>().toggle(recipe);
                },
              ),

              // Menu ubah dan hapus
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _editRecipeName();
                  } else if (value == 'delete') {
                    _deleteRecipe();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined),
                        SizedBox(width: 8),
                        Text('Ubah nama'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Hapus'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                alignment: Alignment.center,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onDoubleTap: _onDoubleTap,
                    child: Stack(
                      fit: StackFit.expand,
                      alignment: Alignment.center,
                      children: [
                        RecipeHero(
                          recipeId: recipe.id,
                          child: CachedNetworkImage(
                            imageUrl: recipe.image,
                            fit: BoxFit.cover,
                            placeholder: (context, url) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            },
                            errorWidget: (context, url, error) {
                              return Image.asset(
                                'assets/images/placeholder.png',
                                fit: BoxFit.cover,
                              );
                            },
                          ),
                        ),

                        IgnorePointer(
                          child: ScaleTransition(
                            scale: _heartAnimation,
                            child: AnimatedBuilder(
                              animation: _heartController,
                              builder: (context, child) {
                                return Opacity(
                                  opacity: 1 - _heartController.value,
                                  child: child,
                                );
                              },
                              child: const Icon(
                                Icons.favorite,
                                size: 96,
                                color: Colors.white,
                                shadows: [
                                  Shadow(
                                    color: Colors.black38,
                                    blurRadius: 12,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Gradient tidak boleh menghalangi sentuhan.
                  const IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black26,
                            Colors.transparent,
                            Colors.black26,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Informasi resep dan pengatur porsi
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${recipe.cuisine} • ${recipe.difficulty} • '
                    '${recipe.totalTimeMinutes} menit',
                    style: textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Text(
                            'Porsi',
                            style: textTheme.titleMedium,
                          ),
                          const Spacer(),
                          IconButton.filledTonal(
                            onPressed:
                                _servings > 1 ? _removeServing : null,
                            icon: const Icon(Icons.remove),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                            ),
                            child: Text(
                              '$_servings',
                              style: textTheme.titleLarge,
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: _addServing,
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total kalori: $totalCalories kkal',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Bahan',
                    style: textTheme.titleLarge,
                  ),
                ],
              ),
            ),
          ),

          // Daftar bahan
          SliverList.builder(
            itemCount: recipe.ingredients.length,
            itemBuilder: (context, index) {
              final item = recipe.ingredients[index];

              return ListTile(
                dense: true,
                leading: const Icon(Icons.check_circle_outline),
                title: Text(item),
              );
            },
          ),

          // Judul langkah memasak
          if (recipe.instructions.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Text(
                  'Langkah',
                  style: textTheme.titleLarge,
                ),
              ),
            ),

          // Daftar langkah memasak
          if (recipe.instructions.isNotEmpty)
            SliverList.builder(
              itemCount: recipe.instructions.length,
              itemBuilder: (context, index) {
                return ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 12,
                    child: Text('${index + 1}'),
                  ),
                  title: Text(recipe.instructions[index]),
                );
              },
            ),

          const SliverToBoxAdapter(
            child: SizedBox(height: 24),
          ),
        ],
      ),
    );
  }
}
