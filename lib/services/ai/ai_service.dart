import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../models/image_comparison_result.dart';
import '../../config/ai_config.dart';
import '../../core/prompts/comparison_prompts.dart';

class AIService {
  late final GenerativeModel _model;

  AIService() {
    if (!AIConfig.isConfigured) {
      debugPrint('Warning: API Key not found in .env');
    }

    _model = GenerativeModel(
      model: AIConfig.model,
      apiKey: AIConfig.apiKey,
      generationConfig: GenerationConfig(
        temperature: AIConfig.temperature,
        maxOutputTokens: AIConfig.maxOutputTokens,
        responseMimeType: 'application/json',
      ),
    );
  }

  Future<ImageComparisonResult> compareImages(
    File referenceImage,
    File inspectionImage,
  ) async {
    if (!AIConfig.isConfigured) {
      throw Exception('API Key not configured. Check .env file');
    }

    try {
      if (!await referenceImage.exists() || !await inspectionImage.exists()) {
        throw Exception('Images not found on device');
      }

      final refBytes = await referenceImage.readAsBytes();
      final inspBytes = await inspectionImage.readAsBytes();

      final content = [
        Content.multi([
          TextPart(ComparisonPrompts.getFullPrompt()), 
          DataPart('image/jpeg', refBytes),
          DataPart('image/jpeg', inspBytes),
        ]),
      ];

      final response = await _model.generateContent(content).timeout(
        AIConfig.requestTimeout,
        onTimeout: () => throw Exception('Timeout exceeded! Check your connection'),
      );

      final text = response.text;
      
      if (text == null || text.isEmpty) {
        if (response.promptFeedback?.blockReason != null) {
           throw Exception('Blocked by AI: ${response.promptFeedback!.blockReason}');
        }
        throw Exception('AI did not return any analysis');
      }

      // Parse do JSON com tratamento robusto
      return _parseResponse(text);

    } catch (e) {
      _handleError(e);
      rethrow; 
    }
  }

  ImageComparisonResult _parseResponse(String text) {
    try {
      String cleanJson = text.trim();
      
      // Remove markdown
      if (cleanJson.startsWith('```')) {
         cleanJson = cleanJson.replaceAll(RegExp(r'^```json\s*|```\s*$'), '');
      }

      final startBracket = cleanJson.indexOf('{');
      final endBracket = cleanJson.lastIndexOf('}');
      
      if (startBracket != -1 && endBracket != -1 && endBracket > startBracket) {
        cleanJson = cleanJson.substring(startBracket, endBracket + 1);
      }

      // Tenta fazer o parse
      final jsonMap = jsonDecode(cleanJson) as Map<String, dynamic>;
      return ImageComparisonResult.fromJson(jsonMap);
      
    } catch (e) {
      debugPrint('JSON Parse Error: $e');
      debugPrint('Raw response: $text');
      
      // Verifica se a resposta foi truncada (nao termina com })
      if (!text.trim().endsWith('}')) {
        throw Exception('Response was cut off! Try again');
      }
      
      throw Exception('Error processing AI response! Invalid format');
    }
  }

  void _handleError(Object e) {
    final errorMsg = e.toString();
    
    if (errorMsg.contains('SAFETY') || errorMsg.contains('BLOCKED')) {
      throw Exception('Image blocked due to unsafe content');

    } else if (errorMsg.contains('403') || errorMsg.contains('API_KEY')) {
      throw Exception('Invalid or expired API Key');

    } else if (errorMsg.contains('SocketException') || errorMsg.contains('Network')) {
      throw Exception('No internet connection');

    } else if (errorMsg.contains('429') || errorMsg.contains('RESOURCE_EXHAUSTED')) {
      throw Exception('Server busy! Try again in a few seconds');
    }
    
    if (AIConfig.isDebug) {
      debugPrint('AI Error: $e');
    }
  }
}