import 'package:flutter_gemma/core/api/flutter_gemma.dart';
import 'package:flutter_gemma/core/message.dart';
import 'package:flutter_gemma/core/model.dart';

class GemmaService {
  static bool _isInstalled = false;

  static bool get isInstalled => _isInstalled;

  static Future<void> installModel() async {
    try {
      await FlutterGemma.installModel(modelType: ModelType.gemmaIt)
          .fromAsset('assets/model/gemma3-270m-it-q8.task')
          .install();
      _isInstalled = true;
    } catch (e) {
      _isInstalled = false;
      rethrow;
    }
  }

  static Future<String> generateResponse(String userMessage) async {
    if (!_isInstalled) {
      throw Exception('Model not installed. Call installModel() first.');
    }

    try {
      final model = await FlutterGemma.getActiveModel();

      final chat = await model.createChat();

      await chat.addQueryChunk(
          Message.text(text: userMessage, isUser: true)
      );

      final response = await chat.generateChatResponse();


      return response.toString().trim().replaceAll('TextResponse("', '')
          .replaceAll('")', '');
    } catch (e) {
      throw Exception('Failed to generate response: $e');
    }
  }
}