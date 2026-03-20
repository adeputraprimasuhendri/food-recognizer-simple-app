import 'dart:io';
import 'package:flutter/material.dart';
import 'package:foodrecognizer/model/food_recognition_result.dart';
import 'package:foodrecognizer/service/meal_db_service.dart';

import '../model/meal.dart';

class DetailPage extends StatefulWidget {
  final File image;
  final FoodRecognitionResult result;

  const DetailPage({super.key, required this.image, required this.result});

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  final MealDbService _mealDbService = MealDbService();
  Future<List<Meal>>? _relatedMealsFuture;

  @override
  void initState() {
    super.initState();
    // Don't search for background or invalid labels
    if (widget.result.label != '__background__' &&
        !widget.result.label.startsWith('/g/')) {
      _relatedMealsFuture = _mealDbService.searchMeals(widget.result.label);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Identification Result')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildInferenceResult(context),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 16),
              _buildRelatedMealsSection(context),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Back to Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInferenceResult(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16.0),
          child: Image.file(widget.image, height: 300, fit: BoxFit.cover),
        ),
        const SizedBox(height: 24),
        Text(
          'Recognized Food:',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          widget.result.label,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Confidence Score:',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text(
          '${(widget.result.score * 100).toStringAsFixed(2)}%',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
      ],
    );
  }

  Widget _buildRelatedMealsSection(BuildContext context) {
    if (_relatedMealsFuture == null) {
      return const SizedBox.shrink();
    }

    return FutureBuilder<List<Meal>>(
      future: _relatedMealsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text('No related meal information found.'),
          );
        }

        final meals = snapshot.data!;
        // Displaying the first related meal found
        final meal = meals.first;

        return _buildMealDetail(context, meal);
      },
    );
  }

  Widget _buildMealDetail(BuildContext context, Meal meal) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle(context, 'Ingredients'),
            ...meal.ingredients.map(
              (ing) => Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 2.0,
                  horizontal: 8.0,
                ),
                child: Text('• ${ing['measure']} ${ing['ingredient']}'),
              ),
            ),
            const SizedBox(height: 16),
            _buildSectionTitle(context, 'Instructions'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(meal.instructions, textAlign: TextAlign.justify),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}
