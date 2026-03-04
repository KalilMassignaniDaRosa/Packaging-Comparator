import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/reference_item.dart';

class ReferenceService {
  static const String _prefsKey = 'saved_references';

  static Future<String> get _referencesDirectory async {
    final appDir = await getApplicationDocumentsDirectory();
    final refDir = Directory(path.join(appDir.path, 'references'));
    if (!await refDir.exists()) {
      await refDir.create(recursive: true);
    }
    return refDir.path;
  }

  static Future<List<ReferenceItem>> loadReferences() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_prefsKey);
    
    if (data == null || data.isEmpty) return [];
    
    try {
      final List<dynamic> jsonList = jsonDecode(data);
      return jsonList.map((json) => ReferenceItem.fromJson(json)).toList();
    } catch (e) {
      // Retorna vazio se o JSON estiver corrompido
      return []; 
    }
  }

  static Future<void> saveReferences(List<ReferenceItem> references) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = references.map((ref) => ref.toJson()).toList();
    await prefs.setString(_prefsKey, jsonEncode(jsonList));
  }

  static Future<ReferenceItem> addReference({
    required File imageFile,
    required String name,
    String? description,
  }) async {
    final refDir = await _referencesDirectory;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final filename = 'ref_$timestamp${path.extension(imageFile.path)}';
    final newPath = path.join(refDir, filename);
    
    // Copia a imagem para o armazenamento seguro do app
    await imageFile.copy(newPath);

    final reference = ReferenceItem(
      id: timestamp.toString(),
      name: name,
      imagePath: newPath,
      createdAt: DateTime.now(),
      description: description,
    );

    final references = await loadReferences();
    // Adiciona no inicio da lista
    references.insert(0, reference); 
    await saveReferences(references);

    return reference;
  }

  static Future<void> deleteReference(String id) async {
    final references = await loadReferences();
    final index = references.indexWhere((ref) => ref.id == id);
    
    if (index != -1) {
      final reference = references[index];
      
      // Deleta o arquivo fisico
      final file = File(reference.imagePath);
      if (await file.exists()) {
        await file.delete();
      }

      // Remove da lista
      references.removeAt(index);
      await saveReferences(references);
    }
  }
}