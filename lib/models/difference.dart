class Difference {
  final String type;
  final String location;
  final String description;
  final String severity;
  final String impact;

  const Difference({
    required this.type,
    required this.location,
    required this.description,
    required this.severity,
    required this.impact,
  });

  factory Difference.fromJson(Map<String, dynamic> json) {
    return Difference(
      type: json['type']?.toString() ?? 'other',
      location: json['location']?.toString() ?? 'Location not specified',
      description: json['description']?.toString() ?? '',
      severity: json['severity']?.toString() ?? 'low',
      impact: json['impact']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'location': location,
      'description': description,
      'severity': severity,
      'impact': impact,
    };
  }

  // Retorna label para a UI
  String get severityLabel {
    final s = severity.toLowerCase().trim();
    if (s.contains('high') || s.contains('alta')) return 'HIGH';
    if (s.contains('medium') || s.contains('media') || s.contains('média')) return 'MEDIUM';
    return 'LOW';
  }

  // Converte codigo
  String get typeLabel {
    switch (type.toLowerCase().trim()) {
      case 'missing_text': return 'Missing Text';
      case 'color_variation': return 'Color Variation';
      case 'print_error': return 'Print Error';
      case 'alignment_issue': return 'Alignment Issue';
      case 'barcode_issue': return 'Barcode Issue';
      case 'structural_damage': return 'Structural Damage';
      case 'graphic_error': return 'Graphic Error';
      case 'contamination': return 'Contamination';
      case 'other': return 'Other';
      default: return type.replaceAll('_', ' ').toUpperCase();
    }
  }
}