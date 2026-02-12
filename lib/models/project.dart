import 'element_models.dart';
import 'label_config.dart';

/// Project model for saving and loading label designs
class LabelProject {
  final String id;
  final String name;
  final DateTime createdAt;
  final DateTime modifiedAt;
  final LabelConfig config;
  final List<LabelElement> elements;

  LabelProject({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.modifiedAt,
    required this.config,
    required this.elements,
  });

  LabelProject copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    DateTime? modifiedAt,
    LabelConfig? config,
    List<LabelElement>? elements,
  }) {
    return LabelProject(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      modifiedAt: modifiedAt ?? this.modifiedAt,
      config: config ?? this.config,
      elements: elements ?? this.elements,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'createdAt': createdAt.toIso8601String(),
    'modifiedAt': modifiedAt.toIso8601String(),
    'config': config.toJson(),
    'elements': elements.map((e) => e.toJson()).toList(),
  };

  factory LabelProject.fromJson(Map<String, dynamic> json) {
    final elementsList =
        (json['elements'] as List<dynamic>?)
            ?.map((e) => elementFromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    return LabelProject(
      id: json['id'] as String,
      name: json['name'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      modifiedAt: DateTime.parse(json['modifiedAt'] as String),
      config: LabelConfig.fromJson(json['config'] as Map<String, dynamic>),
      elements: elementsList,
    );
  }

  /// Create a new empty project
  factory LabelProject.create({
    required String name,
    required LabelConfig config,
  }) {
    final now = DateTime.now();
    return LabelProject(
      id: now.millisecondsSinceEpoch.toString(),
      name: name,
      createdAt: now,
      modifiedAt: now,
      config: config,
      elements: [],
    );
  }
}
