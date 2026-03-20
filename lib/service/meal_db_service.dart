import 'package:http/http.dart' as http;

import '../model/meal.dart';

class MealDbService {
  static const String _baseUrl = 'https://www.themealdb.com/api/json/v1/1';

  Future<List<Meal>> searchMeals(String query) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/search.php?s=$query'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['meals'] == null) {
          return [];
        }
        return (data['meals'] as List).map((m) => Meal.fromJson(m)).toList();
      } else {
        throw Exception('Failed to load meals');
      }
    } catch (e) {
      return [];
    }
  }
}
