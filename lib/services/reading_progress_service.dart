import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';

class ReadingProgressService {
  ReadingProgressService._();

  static final ReadingProgressService instance = ReadingProgressService._();

  String _key(String workId) {
    final userId = AuthService.instance.currentUser?.id ?? 'anonyme';
    return 'last_page_${userId}_$workId';
  }

  Future<int> lastPage(String workId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_key(workId)) ?? 1;
  }

  Future<void> savePage(String workId, int page) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key(workId), page);
  }
}