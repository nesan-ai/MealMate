import 'package:material_ui/material_ui.dart';
import '../models/category.dart';
import '../models/meal.dart';
import '../services/meal_api.dart';
import '../services/favorites_storage.dart';

final api = MealApi();
final storage = FavoritesStorage();

Widget foodImage(String url, {double? height, double? width}) {
  return Image.network(
    url,
    height: height,
    width: width,
    fit: BoxFit.cover,
    errorBuilder: (context, error, stackTrace) =>
        const Icon(Icons.restaurant, size: 40),
  );
}

class DataView<T> extends StatefulWidget {
  final Future<T> Function() load;
  final Widget Function(T) builder;

  const DataView({
    super.key,
    required this.load,
    required this.builder,
  });

  @override
  State<DataView<T>> createState() => _DataViewState<T>();
}

class _DataViewState<T> extends State<DataView<T>> {
  late Future<T> future;

  @override
  void initState() {
    super.initState();
    future = widget.load();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Unable to load data. Check your internet.'),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      future = widget.load();
                    });
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        return widget.builder(snapshot.data as T);
      },
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DataView<List<Category>>(
      load: api.fetchCategories,
      builder: (categories) => GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 1.3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];

          return Card(
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MealListScreen(
                      category: category.name,
                    ),
                  ),
                );
              },
              child: Column(
                children: [
                  Expanded(
                    child: foodImage(category.image),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(category.name),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class MealList extends StatelessWidget {
  final List<Meal> meals;
  final VoidCallback? onReturn;

  const MealList({
    super.key,
    required this.meals,
    this.onReturn,
  });

  @override
  Widget build(BuildContext context) {
    if (meals.isEmpty) {
      return const Center(child: Text('No meals found'));
    }

    return ListView.builder(
      itemCount: meals.length,
      itemBuilder: (context, index) {
        final meal = meals[index];

        return Card(
          child: ListTile(
            leading: foodImage(
              meal.image,
              width: 60,
              height: 60,
            ),
            title: Text(meal.name),
            subtitle: Text(meal.area),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => MealDetailScreen(id: meal.id),
                ),
              );
              onReturn?.call();
            },
          ),
        );
      },
    );
  }
}

class MealListScreen extends StatelessWidget {
  final String category;

  const MealListScreen({
    super.key,
    required this.category,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(category)),
      body: DataView<List<Meal>>(
        load: () => api.fetchMeals(category),
        builder: (meals) => MealList(meals: meals),
      ),
    );
  }
}

class MealDetailScreen extends StatefulWidget {
  final String id;

  const MealDetailScreen({
    super.key,
    required this.id,
  });

  @override
  State<MealDetailScreen> createState() =>
      _MealDetailScreenState();
}

class _MealDetailScreenState
    extends State<MealDetailScreen> {
  bool favorite = false;
  bool saving = false;
  bool ready = false;

  @override
  void initState() {
    super.initState();
    checkFavorite();
  }

  Future<void> checkFavorite() async {
    try {
      final ids = await storage.loadFavorites();
      if (!mounted) return;
      setState(() {
        favorite = ids.contains(widget.id);
        ready = true;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot load favorites')),
      );
    }
  }

  Future<void> toggleFavorite() async {
    setState(() => saving = true);

    try {
      final ids = await storage.loadFavorites();

      if (ids.contains(widget.id)) {
        ids.remove(widget.id);
      } else {
        ids.add(widget.id);
      }

      await storage.saveFavorites(ids);

      if (!mounted) return;
      setState(() {
        favorite = ids.contains(widget.id);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot save favorite')),
      );
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipe Details'),
        actions: [
          IconButton(
            onPressed: !ready || saving ? null : toggleFavorite,
            icon: Icon(
              favorite ? Icons.favorite : Icons.favorite_border,
              color: Colors.red,
            ),
          ),
        ],
      ),
      body: DataView<Meal>(
        load: () => api.fetchMealDetail(widget.id),
        builder: (meal) => SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              foodImage(
                meal.image,
                height: 250,
                width: double.infinity,
              ),
              const SizedBox(height: 15),
              Text(
                meal.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text('${meal.category} | ${meal.area}'),
              const SizedBox(height: 20),
              const Text(
                'Ingredients',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              for (final ingredient in meal.ingredients)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text('• $ingredient'),
                ),
              const SizedBox(height: 20),
              const Text(
                'Cooking Instructions',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(meal.instructions),
            ],
          ),
        ),
      ),
    );
  }
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final controller = TextEditingController();
  String query = '';
  int searchNumber = 0;

  void search() {
    setState(() {
      query = controller.text.trim();
      searchNumber++;
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => search(),
            decoration: InputDecoration(
              hintText: 'Search meal name',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: const Icon(Icons.search),
                onPressed: search,
              ),
            ),
          ),
        ),
        Expanded(
          child: query.isEmpty
              ? const Center(child: Text('Enter a meal name'))
              : DataView<List<Meal>>(
                  key: ValueKey(searchNumber),
                  load: () => api.searchMeals(query),
                  builder: (meals) => MealList(meals: meals),
                ),
        ),
      ],
    );
  }
}

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() =>
      _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  int refresh = 0;

  Future<List<Meal>> loadMeals() async {
    final ids = await storage.loadFavorites();
    final meals = <Meal>[];

    for (final id in ids) {
      meals.add(await api.fetchMealDetail(id));
    }

    return meals;
  }

  @override
  Widget build(BuildContext context) {
    return DataView<List<Meal>>(
      key: ValueKey(refresh),
      load: loadMeals,
      builder: (meals) {
        if (meals.isEmpty) {
          return const Center(
            child: Text('No favorites saved yet'),
          );
        }

        return MealList(
          meals: meals,
          onReturn: () {
            if (mounted) {
              setState(() => refresh++);
            }
          },
        );
      },
    );
  }
}

