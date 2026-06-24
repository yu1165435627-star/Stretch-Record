import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../models/joint_tag_model.dart';
import '../constants/default_joint_tags.dart';
import 'auth_service.dart';
import 'preferences_service.dart';

class JointTagService {
  JointTagService._();
  static final JointTagService instance = JointTagService._();

  String _storageKey(String userId) => 'joint_tags_$userId';

  List<JointTagModel> getAllForCurrentUser() {
    final userId = AuthService.instance.therapistId;
    if (userId == null) return [];

    final raw = PreferencesService.instance.prefs.getString(_storageKey(userId));
    if (raw == null) return [];

    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((item) => JointTagModel.fromMap(Map<String, dynamic>.from(item)))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  List<String> getTagNames() {
    return getAllForCurrentUser().map((t) => t.name).toList();
  }

  Future<void> seedDefaultsIfNeeded(String userId) async {
    final key = _storageKey(userId);
    if (PreferencesService.instance.prefs.containsKey(key)) return;

    final now = DateTime.now();
    final tags = DefaultJointTags.presets
        .map(
          (name) => JointTagModel(
            id: const Uuid().v4(),
            userId: userId,
            name: name,
            createdAt: now,
          ),
        )
        .toList();
    await _save(userId, tags);
  }

  Future<void> add(String name) async {
    final userId = AuthService.instance.therapistId!;
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    final tags = getAllForCurrentUser();
    if (tags.any((t) => t.name == trimmed)) return;

    tags.add(
      JointTagModel(
        id: const Uuid().v4(),
        userId: userId,
        name: trimmed,
        createdAt: DateTime.now(),
      ),
    );
    await _save(userId, tags);
  }

  Future<void> delete(JointTagModel tag) async {
    final userId = AuthService.instance.therapistId!;
    final tags = getAllForCurrentUser()..removeWhere((t) => t.id == tag.id);
    await _save(userId, tags);
  }

  Future<void> _save(String userId, List<JointTagModel> tags) async {
    final encoded = jsonEncode(tags.map((t) => t.toMap()).toList());
    await PreferencesService.instance.prefs.setString(_storageKey(userId), encoded);
  }
}
