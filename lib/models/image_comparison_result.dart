import 'comparison_metrics.dart';
import 'difference.dart';

class ImageComparisonResult {
  final String verdict;
  final double confidence;
  final String summary;
  final String analysis;
  final List<Difference> differences;
  final ComparisonMetrics metrics;
  final String recommendation;

  const ImageComparisonResult({
    required this.verdict,
    required this.confidence,
    required this.summary,
    required this.analysis,
    required this.differences,
    required this.metrics,
    required this.recommendation,
  });

  // Helper para verificar aprovacao
  bool get isApproved {
    final v = verdict.trim().toUpperCase();
    return v == 'APPROVED' || v == 'APROVADA';
  }

  factory ImageComparisonResult.fromJson(Map<String, dynamic> json) {
    return ImageComparisonResult(
      // O padrao e rejeitar
      verdict: json['verdict']?.toString() ?? 'REJECTED',
      confidence: double.tryParse(json['confidence']?.toString() ?? '0.0') ?? 0.0,
      summary: json['summary']?.toString() ?? 'No summary available.',
      analysis: json['analysis']?.toString() ?? '',
      
      // Tratamento robusto de lista
      differences: (json['differences'] as List<dynamic>?)
              ?.map((e) => Difference.fromJson(e as Map<String, dynamic>))
              .toList() ?? [],
      metrics: ComparisonMetrics.fromJson(json['metrics'] ?? {}),
      recommendation: json['recommendation']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'verdict': verdict,
      'confidence': confidence,
      'summary': summary,
      'analysis': analysis,
      'differences': differences.map((e) => e.toJson()).toList(),
      'metrics': metrics.toJson(),
      'recommendation': recommendation,
    };
  }
}