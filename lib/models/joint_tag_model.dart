class JointTagModel {
  JointTagModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String name;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'id': id,
        'userId': userId,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory JointTagModel.fromMap(Map<String, dynamic> map) => JointTagModel(
        id: map['id'] as String,
        userId: map['userId'] as String,
        name: map['name'] as String,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );
}
