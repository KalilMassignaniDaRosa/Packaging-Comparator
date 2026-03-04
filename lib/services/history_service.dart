import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as path;

import '../models/history_item.dart';
import '../models/image_comparison_result.dart';

class HistoryService {
  static const String _keyHistory = 'history_items_v2'; 

  // Busca a lista de historico do armazenamento local
  Future<List<HistoryItem>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_keyHistory);
    if (jsonString == null) return [];

    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((e) => HistoryItem.fromJson(e)).toList();
    } catch (e) {
      debugPrint('Error loading history: $e');
      return [];
    }
  }

  // Salva um novo resultado movendo as imagens para pasta persistente
  Future<void> saveResult(
    ImageComparisonResult result,
    File referenceImage,
    File inspectionImage,
  ) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final historyDir = Directory(path.join(directory.path, 'history_images'));
      
      if (!await historyDir.exists()) {
        await historyDir.create(recursive: true);
      }

      final timestamp = DateTime.now();
      final id = timestamp.millisecondsSinceEpoch.toString();

      // Define caminhos permanentes para as imagens
      final newRefPath = path.join(historyDir.path, 'ref_$id.jpg');
      final newInspPath = path.join(historyDir.path, 'insp_$id.jpg');

      // Copia do cache/temporario para o armazenamento do app
      await referenceImage.copy(newRefPath);
      await inspectionImage.copy(newInspPath);

      final item = HistoryItem(
        id: id,
        timestamp: timestamp,
        referenceImagePath: newRefPath,
        inspectionImagePath: newInspPath,
        result: result,
      );

      final currentList = await getHistory();
      // Adiciona no topo da lista
      currentList.insert(0, item); 

      // Mantem apenas os 50 registros mais recentes para economizar espaco
      if (currentList.length > 50) {
        final removedItem = currentList.removeLast();
        _deleteFile(removedItem.referenceImagePath);
        _deleteFile(removedItem.inspectionImagePath);
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _keyHistory,
        jsonEncode(currentList.map((e) => e.toJson()).toList()),
      );
    } catch (e) {
      debugPrint('Error saving history: $e');
      rethrow;
    }
  }

  // Deleta um item especifico e seus arquivos de imagem
  Future<void> deleteItem(String id) async {
    final currentList = await getHistory();
    final index = currentList.indexWhere((item) => item.id == id);

    if (index != -1) {
      final item = currentList[index];
      _deleteFile(item.referenceImagePath);
      _deleteFile(item.inspectionImagePath);

      currentList.removeAt(index);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _keyHistory,
        jsonEncode(currentList.map((e) => e.toJson()).toList()),
      );
    }
  }

  // Limpa todo o historico e deleta a pasta de imagens
  Future<void> clearHistory() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final historyDir = Directory(path.join(directory.path, 'history_images'));
      
      if (await historyDir.exists()) {
        await historyDir.delete(recursive: true);
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyHistory);
    } catch (e) {
      debugPrint('Error on clear history: $e');
    }
  }

  // Funcao auxiliar para deletar arquivos de forma segura
  void _deleteFile(String filePath) {
    try {
      final file = File(filePath);
      if (file.existsSync()) file.deleteSync();
    } catch (e) {
      debugPrint('Error deleting file: $e');
    }
  }
}