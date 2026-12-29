import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/game_models.dart';

class StorageService {
  static const _usersKey = 'md_users';
  static const _sessionKey = 'md_session';
  static const _progressKey = 'md_progress';

  final SharedPreferences prefs;
  StorageService(this.prefs);

  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  List<UserProfile> getUsers() {
    final raw = prefs.getString(_usersKey);
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List).cast<dynamic>();
    return list.map((e) => UserProfile.fromJson(Map<String, dynamic>.from(e as Map))).toList();
  }

  Future<void> saveUsers(List<UserProfile> users) async {
    await prefs.setString(_usersKey, jsonEncode(users.map((u) => u.toJson()).toList()));
  }

  Map<String, dynamic> getSession() {
    final raw = prefs.getString(_sessionKey);
    if (raw == null) return {'userId': null, 'guest': false};
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> saveSession({String? userId, bool guest = false}) async {
    await prefs.setString(_sessionKey, jsonEncode({'userId': userId, 'guest': guest}));
  }

  Future<void> clearSession() async {
    await prefs.remove(_sessionKey);
  }

  UserProgress getProgress(String userId) {
    final raw = prefs.getString(_progressKey);
    if (raw == null) return const UserProgress();
    final all = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    if (!all.containsKey(userId)) return const UserProgress();
    return UserProgress.fromJson(Map<String, dynamic>.from(all[userId] as Map));
  }

  Future<void> saveProgress(String userId, UserProgress progress) async {
    final raw = prefs.getString(_progressKey);
    final all = raw == null ? <String, dynamic>{} : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    all[userId] = progress.toJson();
    await prefs.setString(_progressKey, jsonEncode(all));
  }

  static ({int level, int current, int next}) levelFromXp(int xp) {
    int level = 1;
    int remaining = xp;
    int need = 100;
    while (remaining >= need) {
      remaining -= need;
      level++;
      need = 100 + (level - 1) * 25;
      if (level > 99) break;
    }
    return (level: level, current: remaining, next: need);
  }
}
