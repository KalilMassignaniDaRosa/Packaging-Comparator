import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

class CameraService {
  static final ImagePicker _picker = ImagePicker();

  static Future<bool> requestCameraPermission() async {
    final status = await Permission.camera.request();
    return status.isGranted;
  }

  // Usa camera nativa
  static Future<File?> takePicture() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
      );
      
      if (image != null) {
        return File(image.path);
      }
      return null;
    } catch (e) {
      debugPrint('Error taking picture: $e');
      return null;
    }
  }

  // Otimiza a imagem para envio
  static Future<File> optimizeImage(File originalFile) async {
    try {
      final directory = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = path.join(
        directory.path,
        'comp_$timestamp.jpg',
      );

      // Garante que o arquivo original esta completo antes de ler
      if (!await originalFile.exists() || await originalFile.length() == 0) {
        return originalFile;
      }

      final result = await FlutterImageCompress.compressAndGetFile(
        originalFile.absolute.path,
        filePath,
        quality: 80,
        minWidth: 1080,
        minHeight: 1080,
        format: CompressFormat.jpeg,
        keepExif: false,
      );

      if (result == null || await result.length() == 0) {
        return await originalFile.copy(filePath);
      }

      return File(result.path);
    } catch (e) {
      debugPrint("Error optimizing image: $e");
      return originalFile;
    }
  }
}