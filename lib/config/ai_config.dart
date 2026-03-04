import 'package:flutter_dotenv/flutter_dotenv.dart';

class AIConfig {
  // Modelo
  static const String model = 'gemini-2.5-flash'; 
  static String get apiKey => dotenv.env['GEMINI_API_KEY'] ?? '';

  // Logs
  static const bool isDebug = true;

  // Parametros de Resposta

  // Temperature 0.1: Quase deterministico 
  // Essencial para analisar defeitos sem inventar
  static const double temperature = 0.1;

  // Limite de tokens de saida
  static const int maxOutputTokens = 8192;
  
  // Timeout de 90s
  static const Duration requestTimeout = Duration(seconds: 90);

  // Verifica se a chave esta presente
  static bool get isConfigured => apiKey.isNotEmpty;
}