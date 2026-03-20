class FoodRecognitionResult {
  final String label;
  final double score;

  FoodRecognitionResult(this.label, this.score);

  @override
  String toString() {
    return 'FoodRecognitionResult(label: $label, score: $score)';
  }
}
