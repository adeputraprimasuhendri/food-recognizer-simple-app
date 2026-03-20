import 'dart:developer';
import 'dart:io';
import 'dart:isolate';
import 'package:firebase_ml_model_downloader/firebase_ml_model_downloader.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class LiteRtService {
  final modelPath = 'assets/food_recognizer_model.tflite';
  final labelsPath = 'assets/labels.txt';
  final firebaseModelName = 'food-recognizer';

  List<String>? _labels;
  Uint8List? _modelBytes;
  List<int>? _inputShape;
  List<int>? _outputShape;
  TensorType? _inputType;
  TensorType? _outputType;

  Future<void> initModel() async {
    try {
      // 1. Try to load labels first
      final labelData = await rootBundle.loadString(labelsPath);
      _labels =
          labelData.split('\n').where((s) => s.trim().isNotEmpty).toList();
      log('Labels loaded: ${_labels!.length} items');

      // 2. Try to download/get model from Firebase ML
      try {
        log(
          'Attempting to download model from Firebase ML: $firebaseModelName',
        );
        final customModel = await FirebaseModelDownloader.instance.getModel(
          firebaseModelName,
          FirebaseModelDownloadType.localModelUpdateInBackground,
          FirebaseModelDownloadConditions(
            iosAllowsCellularAccess: true,
            iosAllowsBackgroundDownloading: true,
            androidChargingRequired: false,
            androidWifiRequired: false,
            androidDeviceIdleRequired: false,
          ),
        );

        _modelBytes = await customModel.file.readAsBytes();
        log('Model loaded from Firebase ML: ${customModel.name}');
      } catch (e) {
        log(
          'Failed to load model from Firebase ML, falling back to local asset: $e',
        );
        _modelBytes = await _loadModelAsset(modelPath);
        log('Model loaded from local asset');
      }

      if (_modelBytes == null) {
        throw Exception(
          'Failed to load model bytes from both Firebase and local assets',
        );
      }

      // 3. Initialize interpreter to get shapes and types
      final tempInterpreter = Interpreter.fromBuffer(_modelBytes!);

      final inputTensor = tempInterpreter.getInputTensors().first;
      _inputShape = inputTensor.shape;
      _inputType = inputTensor.type;

      final outputTensor = tempInterpreter.getOutputTensors().first;
      _outputShape = outputTensor.shape;
      _outputType = outputTensor.type;

      tempInterpreter.close();

      log(
        'Model initialized: Input($_inputType $_inputShape), Output($_outputType $_outputShape)',
      );

      if (_labels!.length < _outputShape![1]) {
        log(
          'WARNING: The number of labels (${_labels!.length}) is less than the model output size (${_outputShape![1]})',
        );
      }
    } catch (e) {
      log('Error initializing model: $e');
    }
  }

  Future<Uint8List> _loadModelAsset(String path) async {
    final data = await rootBundle.load(path);
    return data.buffer.asUint8List();
  }

  Future<Map<String, dynamic>> inference(File imageFile) async {
    if (_modelBytes == null ||
        _labels == null ||
        _inputShape == null ||
        _outputShape == null) {
      throw Exception('Model not initialized');
    }

    final receivePort = ReceivePort();
    await Isolate.spawn(
      _inferenceIsolate,
      _InferenceData(
        receivePort.sendPort,
        imageFile.path,
        _modelBytes!,
        _labels!,
        _inputShape!,
        _outputShape!,
        _inputType ?? TensorType.uint8,
        _outputType ?? TensorType.uint8,
      ),
    );

    final result = await receivePort.first as Map<String, dynamic>;
    return result;
  }

  static void _inferenceIsolate(_InferenceData data) async {
    try {
      final interpreter = Interpreter.fromBuffer(data.modelBytes);

      final imageBytes = await File(data.imagePath).readAsBytes();
      final image = img.decodeImage(imageBytes);
      if (image == null) {
        data.sendPort.send({'error': 'Failed to decode image'});
        return;
      }

      final inputSize = data.inputShape[1];
      final resizedImage = img.copyResize(
        image,
        width: inputSize,
        height: inputSize,
      );

      Object input;
      if (data.inputType == TensorType.uint8) {
        input = List.generate(
          1,
          (_) => List.generate(
            inputSize,
            (y) => List.generate(inputSize, (x) {
              final pixel = resizedImage.getPixel(x, y);
              return [pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt()];
            }),
          ),
        );
      } else {
        input = List.generate(
          1,
          (_) => List.generate(
            inputSize,
            (y) => List.generate(inputSize, (x) {
              final pixel = resizedImage.getPixel(x, y);
              return [
                pixel.r.toDouble() / 255.0,
                pixel.g.toDouble() / 255.0,
                pixel.b.toDouble() / 255.0,
              ];
            }),
          ),
        );
      }

      Object output;
      if (data.outputType == TensorType.uint8) {
        output = List.generate(
          data.outputShape[0],
          (_) => List.generate(data.outputShape[1], (_) => 0),
        );
      } else {
        output = List.generate(
          data.outputShape[0],
          (_) => List.generate(data.outputShape[1], (_) => 0.0),
        );
      }

      interpreter.run(input, output);

      List<num> scores;
      if (output is List<List<int>>) {
        scores = output[0];
      } else if (output is List<List<double>>) {
        scores = output[0];
      } else {
        scores = (output as List)[0].cast<num>();
      }

      var maxScore = -1.0;
      var maxIndex = -1;
      for (var i = 0; i < scores.length; i++) {
        double score = scores[i].toDouble();
        if (score > maxScore) {
          maxScore = score;
          maxIndex = i;
        }
      }

      if (data.outputType == TensorType.uint8) {
        maxScore = maxScore / 255.0;
      }

      String label;
      if (maxIndex >= 0 && maxIndex < data.labels.length) {
        label = data.labels[maxIndex];
      } else if (maxIndex >= 0) {
        label = 'Class Index #$maxIndex (No label provided)';
      } else {
        label = 'Unknown (No prediction made)';
      }

      data.sendPort.send({
        'label': label,
        'score': maxScore,
        'index': maxIndex,
      });

      interpreter.close();
    } catch (e) {
      data.sendPort.send({'error': e.toString()});
    }
  }

  void close() {}
}

class _InferenceData {
  final SendPort sendPort;
  final String imagePath;
  final Uint8List modelBytes;
  final List<String> labels;
  final List<int> inputShape;
  final List<int> outputShape;
  final TensorType inputType;
  final TensorType outputType;

  _InferenceData(
    this.sendPort,
    this.imagePath,
    this.modelBytes,
    this.labels,
    this.inputShape,
    this.outputShape,
    this.inputType,
    this.outputType,
  );
}
