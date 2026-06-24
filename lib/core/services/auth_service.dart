import '../../models/user_model.dart';
import 'joint_tag_service.dart';
import 'preferences_service.dart';

/// 本地免密登录：输入拉伸师姓名即可进入应用。
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  static const _nameKey = 'local_therapist_name';

  UserModel? _cachedUser;

  UserModel? get currentUser => _cachedUser;

  /// 当前拉伸师标识（使用姓名，写入数据库 therapist_name 字段）
  String? get therapistId => _cachedUser?.name;

  String? get therapistName => therapistId;

  bool get isLoggedIn => _cachedUser != null;

  Future<void> loadSession() async {
    final name = PreferencesService.instance.prefs.getString(_nameKey);
    if (name == null || name.trim().isEmpty) {
      _cachedUser = null;
      return;
    }
    _cachedUser = UserModel(id: name.trim(), name: name.trim(), email: '');
  }

  Future<String?> loginWithName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return '请输入拉伸师姓名';
    }

    await PreferencesService.instance.prefs.setString(_nameKey, trimmed);
    _cachedUser = UserModel(id: trimmed, name: trimmed, email: '');
    await JointTagService.instance.seedDefaultsIfNeeded(trimmed);
    return null;
  }

  Future<void> logout() async {
    await PreferencesService.instance.prefs.remove(_nameKey);
    _cachedUser = null;
  }
}
