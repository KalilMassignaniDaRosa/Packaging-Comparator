class ComparisonMetrics {
  final int totalDifferences;
  final int highSeverityCount;
  final int mediumSeverityCount;
  final int lowSeverityCount;
  final bool contaminationFound;

  const ComparisonMetrics({
    required this.totalDifferences,
    required this.highSeverityCount,
    required this.mediumSeverityCount,
    required this.lowSeverityCount,
    required this.contaminationFound,
  });

  factory ComparisonMetrics.fromJson(Map<String, dynamic> json) {
    // Conversao para int/bool
    return ComparisonMetrics(
      totalDifferences: int.tryParse(json['total_differences']?.toString() ?? '0') ?? 0,
      highSeverityCount: int.tryParse(json['high_severity_count']?.toString() ?? '0') ?? 0,
      mediumSeverityCount: int.tryParse(json['medium_severity_count']?.toString() ?? '0') ?? 0,
      lowSeverityCount: int.tryParse(json['low_severity_count']?.toString() ?? '0') ?? 0,
      
      contaminationFound: json['contamination_found'] == true || 
                          json['contamination_found'].toString().toLowerCase() == 'true',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total_differences': totalDifferences,
      'high_severity_count': highSeverityCount,
      'medium_severity_count': mediumSeverityCount,
      'low_severity_count': lowSeverityCount,
      'contamination_found': contaminationFound,
    };
  }
}