import 'image_comparison_result.dart';

class HistoryItem {
  final String id;
  final DateTime timestamp;
  final String referenceImagePath;
  final String inspectionImagePath;
  final ImageComparisonResult result;

  const HistoryItem({
    required this.id,
    required this.timestamp,
    required this.referenceImagePath,
    required this.inspectionImagePath,
    required this.result,
  });

  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    return HistoryItem(
      id: json['id']?.toString() ?? '',
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ?? DateTime.now(),
      referenceImagePath: json['referenceImagePath']?.toString() ?? '',
      inspectionImagePath: json['inspectionImagePath']?.toString() ?? '',
      result: ImageComparisonResult.fromJson(
        json['result'] as Map<String, dynamic>,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'referenceImagePath': referenceImagePath,
      'inspectionImagePath': inspectionImagePath,
      'result': result.toJson(),
    };
  }
}