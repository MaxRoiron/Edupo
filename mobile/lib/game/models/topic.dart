/// A theme of the "structure politique" mode.
class Topic {
  const Topic({required this.id, required this.label, this.description});
  final String id, label;
  final String? description;

  factory Topic.fromJson(Map<String, dynamic> json) => Topic(
    id: json['id'] as String,
    label: json['label'] as String,
    description: json['description'] as String?,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    if (description != null) 'description': description,
  };
}
