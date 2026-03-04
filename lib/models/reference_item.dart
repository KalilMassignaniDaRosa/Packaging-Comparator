class ReferenceItem {
  final String id;
  final String name;
  final String imagePath;
  final DateTime createdAt;
  final String? description;

  const ReferenceItem({
    required this.id,
    required this.name,
    required this.imagePath,
    required this.createdAt,
    this.description,
  });

  factory ReferenceItem.fromJson(Map<String, dynamic> json) {
    return ReferenceItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Sem nome',
      imagePath: json['imagePath']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      description: json['description']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'imagePath': imagePath,
      'createdAt': createdAt.toIso8601String(),
      'description': description,
    };
  }
}