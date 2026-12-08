import 'package:core/core.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A [KeyValueStore] backed by `shared_preferences`, which persists to the
/// platform's local store (localStorage on web, `NSUserDefaults` /
/// `SharedPreferences` on Apple / Android). Suitable for small, non-sensitive
/// session data such as scan history; secrets would warrant secure storage.
class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore(this._prefs);

  final SharedPreferences _prefs;

  /// Opens the platform store. Call once at startup, after the Flutter binding
  /// is initialised.
  static Future<SharedPreferencesStore> open() async =>
      SharedPreferencesStore(await SharedPreferences.getInstance());

  @override
  Future<String?> read(String key) async => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) async =>
      _prefs.setString(key, value);

  @override
  Future<void> remove(String key) async => _prefs.remove(key);
}
