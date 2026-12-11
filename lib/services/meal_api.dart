import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/category.dart';
import '../models/meal.dart';

class MealApi {
  static const String baseUrl =
      'https://www.themealdb.com/api/json/v1/1';

  Future<Map<String, dynamic>> getData(String endpoint) async {
    final response = await http
        .get(Uri.parse('$baseUrl/$endpoint'))
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Failed to load data');
    }

    return jsonDecode(response.body);
  }

  Future<List<Category>> fetchCategories() async {
    final data = await getData('categories.php');
    final List list = data['categories'] ?? [];
    return list.map((e) => Category.fromJson(e)).toList();
  }

  Future<List<Meal>> fetchMeals(String category) async {
    final data = await getData(
      'filter.php?c=${Uri.encodeComponent(category)}',
    );
    final List list = data['meals'] ?? [];
    return list.map((e) => Meal.fromJson(e)).toList();
  }

  Future<Meal> fetchMealDetail(String id) async {
    final data = await getData('lookup.php?i=$id');
    final List list = data['meals'] ?? [];

    if (list.isEmpty) {
      throw Exception('Meal not found');
    }

    return Meal.fromJson(list.first);
  }

  Future<List<Meal>> searchMeals(String name) async {
    final data = await getData(
      'search.php?s=${Uri.encodeComponent(name)}',
    );
    final List list = data['meals'] ?? [];
    return list.map((e) => Meal.fromJson(e)).toList();
  }
}