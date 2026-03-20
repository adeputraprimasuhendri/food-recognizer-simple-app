import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:foodrecognizer/model/food_recognition_result.dart';
import 'package:foodrecognizer/service/lite_rt_service.dart';

class LiteRtController extends ChangeNotifier {
  final LiteRtService service;

  LiteRtController(this.service);

  FoodRecognitionResult? _result;
  FoodRecognitionResult? get result => _result;

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  Future<void> predictImage(File imageFile) async {
    _isBusy = true;
    notifyListeners();

    try {
      final data = await service.inference(imageFile);
      if (data.containsKey('error')) {
        debugPrint('Inference error: ${data['error']}');
      } else {
        debugPrint('Inference Result: ${data['label']} - ${data['score']}');
        _result = FoodRecognitionResult(data['label'], data['score']);
      }
    } catch (e) {
      debugPrint('Error: $e');
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  void close() => service.close();
}
