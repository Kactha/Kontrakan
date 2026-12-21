import '../utils/web_actions.dart';

class SupabaseConfig {
  static const _envUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://rlwrgdywdxmuejdhutiw.supabase.co',
  );
  static const _envPublishableKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_eEgcEDtEb10j8TzCBjYxzg_0qD9Jve3',
  );

  static const _kUrlKey = 'sahlu_supabase_url_v1';
  static const _kAnonKeyKey = 'sahlu_supabase_anon_key_v1';
  static const _kAccessTokenKey = 'sahlu_supabase_access_token_v1';
  static const _kRefreshTokenKey = 'sahlu_supabase_refresh_token_v1';
  static const _kExpiresAtKey = 'sahlu_supabase_expires_at_v1';
  static const _kUserIdKey = 'sahlu_supabase_user_id_v1';

  static String _runtimeUrl = _envUrl;
  static String _runtimeAnonKey = _envPublishableKey;
  static String? _accessToken;
  static String? _refreshToken;
  static int? _expiresAtEpochSec;
  static String? _userId;

  static const String storageBucket = 'kontrakan-images';

  static String get url => _runtimeUrl.trim().replaceAll(RegExp(r'/+$'), '');
  static String get anonKey => _runtimeAnonKey.trim();
  static String? get accessToken => _accessToken;
  static String? get refreshToken => _refreshToken;
  static int? get expiresAtEpochSec => _expiresAtEpochSec;
  static String? get userId => _userId;

  static bool get isConfigured =>
      url.startsWith('https://') && anonKey.length > 20;

  static bool get isPublishableKey => anonKey.startsWith('sb_publishable_');

  static bool get isTokenExpired {
    final exp = _expiresAtEpochSec;
    if (exp == null) return false;
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return nowSec >= (exp - 30); // refresh 30s before expiry
  }

  static void load() {
    final storedUrl = readStorage(_kUrlKey);
    final storedKey = readStorage(_kAnonKeyKey);
    // Auth tokens are stored in tab-isolated sessionStorage so opening Buyer
    // and Owner in two separate browser tabs never overwrites each other's session.
    final storedToken = readSessionStorage(_kAccessTokenKey);
    final storedRefresh = readSessionStorage(_kRefreshTokenKey);
    final storedExp = readSessionStorage(_kExpiresAtKey);
    final storedUid = readSessionStorage(_kUserIdKey);

    if (storedUrl != null && storedUrl.isNotEmpty) {
      _runtimeUrl = storedUrl;
    }
    if (storedKey != null && storedKey.isNotEmpty) {
      _runtimeAnonKey = storedKey;
    }
    if (storedToken != null && storedToken.isNotEmpty) {
      _accessToken = storedToken;
    }
    if (storedRefresh != null && storedRefresh.isNotEmpty) {
      _refreshToken = storedRefresh;
    }
    if (storedExp != null && storedExp.isNotEmpty) {
      _expiresAtEpochSec = int.tryParse(storedExp);
    }
    if (storedUid != null && storedUid.isNotEmpty) {
      _userId = storedUid;
    }
  }

  static void save({required String url, required String anonKey}) {
    _runtimeUrl = url.trim().replaceAll(RegExp(r'/+$'), '');
    _runtimeAnonKey = anonKey.trim();
    if (_runtimeUrl.isEmpty && _runtimeAnonKey.isEmpty) {
      removeStorage(_kUrlKey);
      removeStorage(_kAnonKeyKey);
    } else {
      writeStorage(_kUrlKey, _runtimeUrl);
      writeStorage(_kAnonKeyKey, _runtimeAnonKey);
    }
  }

  static void saveAuthTokens({
    required String accessToken,
    String? refreshToken,
    int? expiresInSeconds,
    String? userId,
  }) {
    _accessToken = accessToken;
    writeSessionStorage(_kAccessTokenKey, accessToken);

    if (refreshToken != null && refreshToken.isNotEmpty) {
      _refreshToken = refreshToken;
      writeSessionStorage(_kRefreshTokenKey, refreshToken);
    }
    if (expiresInSeconds != null && expiresInSeconds > 0) {
      final exp =
          (DateTime.now().millisecondsSinceEpoch ~/ 1000) + expiresInSeconds;
      _expiresAtEpochSec = exp;
      writeSessionStorage(_kExpiresAtKey, exp.toString());
    }
    if (userId != null && userId.isNotEmpty) {
      _userId = userId;
      writeSessionStorage(_kUserIdKey, userId);
    }
  }

  static void saveAccessToken(String? token) {
    if (token == null || token.isEmpty) {
      clearAuthTokens();
    } else {
      _accessToken = token;
      writeSessionStorage(_kAccessTokenKey, token);
    }
  }

  static void clearAuthTokens() {
    _accessToken = null;
    _refreshToken = null;
    _expiresAtEpochSec = null;
    _userId = null;
    removeSessionStorage(_kAccessTokenKey);
    removeSessionStorage(_kRefreshTokenKey);
    removeSessionStorage(_kExpiresAtKey);
    removeSessionStorage(_kUserIdKey);
  }
}
