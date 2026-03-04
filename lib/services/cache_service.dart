import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class CacheService {
  // Remove imagens temporarias antigas para liberar espaço
  // Deleta arquivos que comecam com 'comp_' no diretorio temporario
  static Future<void> cleanUp() async {
    try {
      final tempDir = await getTemporaryDirectory();
      
      if (!tempDir.existsSync()) return;

      // Lista todos os arquivos do diretorio temporario
      final List<FileSystemEntity> files = tempDir.listSync();
      int deletedCount = 0;

      for (var file in files) {
        // Verifica se segue o padrao
        final fileName = file.uri.pathSegments.last;
        
        if (file is File && 
            fileName.startsWith('comp_') && 
            fileName.endsWith('.jpg')) {
          try {
            await file.delete();
            deletedCount++;
          } catch (e) {
            // Ignora erro se o arquivo estiver bloqueado/em uso
            debugPrint('File in use, skipping: $fileName');
          }
        }
      }

      if (deletedCount > 0) {
        debugPrint('CacheService: $deletedCount temporary images removed');
      }
    } catch (e) {
      debugPrint('Cache cleanup failed: $e');
    }
  }
}