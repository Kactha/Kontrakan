import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../config/supabase_config.dart';
import '../models/auth_session.dart';
import '../models/chat_model.dart';
import '../models/kontrakan_model.dart';

class SupabaseAuthResult {
  final UserSession? session;
  final String? error;

  const SupabaseAuthResult({this.session, this.error});
}

class SupabaseService {
  static Map<String, String> _headers({
    bool useAuthToken = true,
    String? contentType,
  }) {
    final hasAccess = useAuthToken && (SupabaseConfig.accessToken?.isNotEmpty ?? false);
    final token = hasAccess ? SupabaseConfig.accessToken! : SupabaseConfig.anonKey;
    return {
      'apikey': SupabaseConfig.anonKey,
      'Authorization': 'Bearer $token',
      'Content-Type': ?contentType,
    };
  }

  static Future<String?> testConnection() async {
    if (!SupabaseConfig.isConfigured) {
      return 'Project URL / Publishable Key Supabase belum diisi.';
    }
    try {
      final uri = Uri.parse(
        '${SupabaseConfig.url}/rest/v1/kontrakan?select=id&limit=1',
      );
      final res = await http
          .get(uri, headers: _headers(useAuthToken: false))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return null;
      }
      if (res.statusCode == 404 || res.body.contains('PGRST205')) {
        return 'Terhubung ke Supabase, tetapi tabel "kontrakan" belum dibuat/diekspor. Jalankan supabase/schema.sql di SQL Editor.';
      }
      if (res.statusCode == 401 || res.statusCode == 403) {
        return 'Akses ditolak (${res.statusCode}). Periksa Publishable/Anon Key dan jalankan GRANT di supabase/schema.sql.';
      }
      return 'Gagal (${res.statusCode}): ${res.body}';
    } catch (e) {
      return 'Tidak dapat terhubung ke Supabase: $e';
    }
  }

  /// Verifies the stored Supabase Auth JWT via `/auth/v1/user` and refreshes it if expired.
  /// Returns a valid `UserSession` loaded strictly from `public.profiles`, or `null` if invalid.
  static Future<UserSession?> verifyOrRefreshSession() async {
    if (!SupabaseConfig.isConfigured) return null;
    if ((SupabaseConfig.accessToken?.isEmpty ?? true) &&
        (SupabaseConfig.refreshToken?.isEmpty ?? true)) {
      return null;
    }

    if (SupabaseConfig.isTokenExpired ||
        (SupabaseConfig.accessToken?.isEmpty ?? true)) {
      final refreshed = await _refreshAccessToken();
      if (!refreshed) {
        SupabaseConfig.clearAuthTokens();
        return null;
      }
    }

    try {
      var res = await http
          .get(
            Uri.parse('${SupabaseConfig.url}/auth/v1/user'),
            headers: _headers(),
          )
          .timeout(const Duration(seconds: 8));

      if (res.statusCode == 401) {
        final refreshed = await _refreshAccessToken();
        if (!refreshed) {
          SupabaseConfig.clearAuthTokens();
          return null;
        }
        res = await http
            .get(
              Uri.parse('${SupabaseConfig.url}/auth/v1/user'),
              headers: _headers(),
            )
            .timeout(const Duration(seconds: 8));
      }

      if (res.statusCode != 200) {
        SupabaseConfig.clearAuthTokens();
        return null;
      }

      final user = jsonDecode(res.body) as Map<String, dynamic>;
      final userId = (user['id'] ?? '').toString();
      final email = (user['email'] ?? '').toString();
      if (userId.isEmpty) {
        SupabaseConfig.clearAuthTokens();
        return null;
      }

      final profile = await _fetchProfile(userId);
      if (profile == null) {
        return null;
      }

      final roleStr = (profile['role'] ?? '').toString();
      if (roleStr != 'buyer' && roleStr != 'owner') {
        SupabaseConfig.clearAuthTokens();
        return null;
      }

      return UserSession(
        id: userId,
        name: (profile['name'] ?? email.split('@').first).toString(),
        email: (profile['email'] ?? email).toString(),
        phone: (profile['phone'] ?? '').toString(),
        role: roleStr == 'owner' ? UserRole.owner : UserRole.buyer,
        propertySummary: profile['property_summary'] as String?,
        avatarUrl: profile['avatar_url'] as String?,
        cityArea: profile['city_area'] as String?,
        address: profile['address'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<bool> _refreshAccessToken() async {
    final refreshToken = SupabaseConfig.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) return false;
    try {
      final res = await http
          .post(
            Uri.parse(
              '${SupabaseConfig.url}/auth/v1/token?grant_type=refresh_token',
            ),
            headers: _headers(
              useAuthToken: false,
              contentType: 'application/json',
            ),
            body: jsonEncode({'refresh_token': refreshToken}),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return false;
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final newAccess = body['access_token'] as String?;
      final newRefresh = body['refresh_token'] as String?;
      final expiresIn = body['expires_in'] as int?;
      final user = body['user'] as Map<String, dynamic>?;
      final userId = user?['id']?.toString();
      if (newAccess == null || newAccess.isEmpty) return false;
      SupabaseConfig.saveAuthTokens(
        accessToken: newAccess,
        refreshToken: newRefresh,
        expiresInSeconds: expiresIn,
        userId: userId,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>?> _fetchProfile(String userId) async {
    try {
      final pRes = await http.get(
        Uri.parse(
          '${SupabaseConfig.url}/rest/v1/profiles?id=eq.$userId&select=*',
        ),
        headers: _headers(),
      );
      if (pRes.statusCode == 200) {
        final list = jsonDecode(pRes.body) as List;
        if (list.isNotEmpty) {
          return list.first as Map<String, dynamic>;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<SupabaseAuthResult> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
  }) async {
    if (!SupabaseConfig.isConfigured) {
      return const SupabaseAuthResult(error: 'Supabase belum dikonfigurasi');
    }
    try {
      final uri = Uri.parse('${SupabaseConfig.url}/auth/v1/signup');
      final res = await http.post(
        uri,
        headers: _headers(useAuthToken: false, contentType: 'application/json'),
        body: jsonEncode({
          'email': email,
          'password': password,
          'data': {'name': name, 'phone': phone, 'role': role.name},
        }),
      );
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode >= 400) {
        return SupabaseAuthResult(
          error: (body['msg'] ??
                  body['error_description'] ??
                  body['message'] ??
                  'Gagal mendaftar')
              .toString(),
        );
      }

      final accessToken = body['access_token'] as String?;
      final refreshToken = body['refresh_token'] as String?;
      final expiresIn = body['expires_in'] as int?;
      final user = body['user'] as Map<String, dynamic>?;
      final userId = (user?['id'] ?? '').toString();

      if (userId.isEmpty || accessToken == null || accessToken.isEmpty) {
        return const SupabaseAuthResult(
          error:
              'Akun dibuat! Cek email Anda untuk verifikasi sebelum masuk.',
        );
      }

      SupabaseConfig.saveAuthTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
        expiresInSeconds: expiresIn,
        userId: userId,
      );

      final profileSummary =
          role == UserRole.owner ? 'Pemilik Kontrakan • $email' : null;
      final profileRes = await http.post(
        Uri.parse('${SupabaseConfig.url}/rest/v1/profiles'),
        headers: {
          ..._headers(contentType: 'application/json'),
          'Prefer': 'resolution=merge-duplicates',
        },
        body: jsonEncode({
          'id': userId,
          'email': email,
          'name': name,
          'phone': phone,
          'role': role.name,
          'property_summary': profileSummary,
        }),
      );

      if (profileRes.statusCode >= 400) {
        SupabaseConfig.clearAuthTokens();
        return SupabaseAuthResult(
          error:
              'Gagal menyimpan profil akun di database (${profileRes.statusCode}). Pastikan supabase/schema.sql sudah dijalankan.',
        );
      }

      final session = UserSession(
        id: userId,
        name: name,
        email: email,
        phone: phone,
        role: role,
        propertySummary: profileSummary,
      );
      return SupabaseAuthResult(session: session);
    } catch (e) {
      return SupabaseAuthResult(error: 'Error jaringan Supabase: $e');
    }
  }

  static Future<SupabaseAuthResult> signIn({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) async {
    if (!SupabaseConfig.isConfigured) {
      return const SupabaseAuthResult(error: 'Supabase belum dikonfigurasi');
    }
    try {
      final uri = Uri.parse(
        '${SupabaseConfig.url}/auth/v1/token?grant_type=password',
      );
      final res = await http.post(
        uri,
        headers: _headers(useAuthToken: false, contentType: 'application/json'),
        body: jsonEncode({'email': email, 'password': password}),
      );
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode >= 400) {
        return SupabaseAuthResult(
          error: (body['error_description'] ??
                  body['msg'] ??
                  'Email atau kata sandi salah')
              .toString(),
        );
      }

      final accessToken = body['access_token'] as String?;
      final refreshToken = body['refresh_token'] as String?;
      final expiresIn = body['expires_in'] as int?;
      final user = body['user'] as Map<String, dynamic>?;
      final userId = (user?['id'] ?? '').toString();
      if (accessToken == null || accessToken.isEmpty || userId.isEmpty) {
        return const SupabaseAuthResult(
          error: 'Respon autentikasi Supabase tidak lengkap.',
        );
      }

      SupabaseConfig.saveAuthTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
        expiresInSeconds: expiresIn,
        userId: userId,
      );

      // Load authoritative role strictly from public.profiles (never user_metadata)
      final profile = await _fetchProfile(userId);
      if (profile == null) {
        SupabaseConfig.clearAuthTokens();
        return const SupabaseAuthResult(
          error:
              'Profil akun tidak ditemukan di tabel public.profiles. Pastikan schema.sql sudah dijalankan dan akun terdaftar.',
        );
      }

      final roleStr = (profile['role'] ?? '').toString();
      if (roleStr != 'buyer' && roleStr != 'owner') {
        SupabaseConfig.clearAuthTokens();
        return const SupabaseAuthResult(
          error: 'Role akun tidak valid di database.',
        );
      }
      final actualRole = roleStr == 'owner' ? UserRole.owner : UserRole.buyer;

      if (actualRole != expectedRole) {
        SupabaseConfig.clearAuthTokens();
        return SupabaseAuthResult(
          error: actualRole == UserRole.owner
              ? 'Email ini terdaftar sebagai Pemilik. Silakan masuk melalui tab Pemilik Kontrakan.'
              : 'Email ini terdaftar sebagai Pembeli. Silakan masuk melalui tab Pembeli / Penyewa.',
        );
      }

      final session = UserSession(
        id: userId,
        name: (profile['name'] ?? email.split('@').first).toString(),
        email: (profile['email'] ?? email).toString(),
        phone: (profile['phone'] ?? '').toString(),
        role: actualRole,
        propertySummary: profile['property_summary'] as String?,
        avatarUrl: profile['avatar_url'] as String?,
        cityArea: profile['city_area'] as String?,
        address: profile['address'] as String?,
      );
      return SupabaseAuthResult(session: session);
    } catch (e) {
      return SupabaseAuthResult(error: 'Error jaringan Supabase: $e');
    }
  }

  static Future<String?> resetPasswordForEmail(String email) async {
    if (!SupabaseConfig.isConfigured) {
      return 'Mode lokal aktif: hubungkan Supabase untuk reset password via email.';
    }
    try {
      final res = await http.post(
        Uri.parse('${SupabaseConfig.url}/auth/v1/recover'),
        headers: _headers(useAuthToken: false, contentType: 'application/json'),
        body: jsonEncode({'email': email.trim().toLowerCase()}),
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return null;
      }
      return 'Gagal mengirim email reset (${res.statusCode}).';
    } catch (e) {
      return 'Error jaringan: $e';
    }
  }

  static Future<String?> updatePassword(String newPassword) async {
    if (!SupabaseConfig.isConfigured || SupabaseConfig.accessToken == null) {
      return null; // Caller falls back to local update
    }
    try {
      final res = await http.put(
        Uri.parse('${SupabaseConfig.url}/auth/v1/user'),
        headers: _headers(contentType: 'application/json'),
        body: jsonEncode({'password': newPassword}),
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return null;
      }
      return 'Gagal mengubah kata sandi di Supabase (${res.statusCode}).';
    } catch (e) {
      return 'Error jaringan: $e';
    }
  }

  static Future<void> signOut() async {
    final token = SupabaseConfig.accessToken;
    // Clear local auth tokens synchronously FIRST so a subsequent login
    // can never inherit a stale userId or accessToken.
    SupabaseConfig.clearAuthTokens();
    if (!SupabaseConfig.isConfigured || token == null || token.isEmpty) {
      return;
    }
    try {
      await http.post(
        Uri.parse('${SupabaseConfig.url}/auth/v1/logout'),
        headers: {
          'apikey': SupabaseConfig.anonKey,
          'Authorization': 'Bearer $token',
        },
      );
    } catch (_) {}
  }

  static Future<bool> updateProfile(UserSession session) async {
    if (!SupabaseConfig.isConfigured || SupabaseConfig.accessToken == null) {
      return false;
    }
    try {
      final res = await http.patch(
        Uri.parse('${SupabaseConfig.url}/rest/v1/profiles?id=eq.${session.id}'),
        headers: _headers(contentType: 'application/json'),
        body: jsonEncode({
          'name': session.name,
          'phone': session.phone,
          'property_summary': session.propertySummary,
          'avatar_url': session.avatarUrl,
          'city_area': session.cityArea,
          'address': session.address,
          'updated_at': DateTime.now().toIso8601String(),
        }),
      );
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  /// Uploads raw image bytes to Supabase Storage scoped to `<folder>/<uid>/<file>`.
  static Future<String?> uploadImage({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
    String folder = 'units',
  }) async {
    if (!SupabaseConfig.isConfigured || SupabaseConfig.accessToken == null) {
      return null;
    }
    try {
      final uid = SupabaseConfig.userId ?? 'anonymous';
      final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final objectPath =
          '$folder/$uid/${DateTime.now().millisecondsSinceEpoch}_$safeName';
      final uri = Uri.parse(
        '${SupabaseConfig.url}/storage/v1/object/${SupabaseConfig.storageBucket}/$objectPath',
      );
      final res = await http.post(
        uri,
        headers: {
          ..._headers(contentType: mimeType),
          'x-upsert': 'true',
        },
        body: bytes,
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return '${SupabaseConfig.url}/storage/v1/object/public/${SupabaseConfig.storageBucket}/$objectPath';
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<List<KontrakanModel>?> fetchKontrakanList() async {
    if (!SupabaseConfig.isConfigured) return null;
    try {
      final res = await http
          .get(
            Uri.parse(
              '${SupabaseConfig.url}/rest/v1/kontrakan?select=*&order=created_at.desc',
            ),
            headers: _headers(useAuthToken: false),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final list = jsonDecode(res.body) as List;
      return list
          .map(
            (e) => KontrakanModel.fromSupabaseJson(e as Map<String, dynamic>),
          )
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<bool> deleteKontrakan(String id) async {
    if (!SupabaseConfig.isConfigured || SupabaseConfig.accessToken == null) {
      return false;
    }
    try {
      final res = await http.delete(
        Uri.parse('${SupabaseConfig.url}/rest/v1/kontrakan?id=eq.$id'),
        headers: _headers(),
      );
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> upsertKontrakan(KontrakanModel k) async {
    if (!SupabaseConfig.isConfigured || SupabaseConfig.accessToken == null) {
      return 'Belum login ke Supabase Auth.';
    }
    try {
      final res = await http.post(
        Uri.parse('${SupabaseConfig.url}/rest/v1/kontrakan'),
        headers: {
          ..._headers(contentType: 'application/json'),
          'Prefer': 'resolution=merge-duplicates',
        },
        body: jsonEncode({
          'id': k.id,
          'owner_id': SupabaseConfig.userId,
          'title': k.title,
          'owner_name': k.ownerName,
          'owner_phone': k.ownerPhone,
          'city_area': k.cityArea,
          'address': k.address,
          'gang_name': k.gangName,
          'distance_to_campus': k.distanceToCampus,
          'monthly_price': k.monthlyPrice,
          'estimated_electricity': k.estimatedElectricity,
          'water_fee': k.waterFee,
          'rt_trash_fee': k.rtTrashFee,
          'deposit_fee': k.depositFee,
          'status': k.status.name,
          'status_note': k.statusNote,
          'petak_type': k.petakType.name,
          'electricity_watt': k.electricityWatt,
          'water_source': k.waterSource,
          'is_motor_accessible': k.isMotorAccessible,
          'is_car_accessible': k.isCarAccessible,
          'is_flood_free': k.isFloodFree,
          'can_monthly': k.canMonthly,
          'can_split_bill': k.canSplitBill,
          'is_oper_kontrak': k.isOperKontrak,
          'rating': k.rating,
          'review_count': k.reviewCount,
          'image_urls': k.imageUrls,
          'facilities': k.facilities,
          'description': k.description,
          'latitude': k.latitude,
          'longitude': k.longitude,
          'check_in_instruction': k.checkInInstruction,
          'updated_at': DateTime.now().toIso8601String(),
        }),
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return null;
      }
      return 'Gagal simpan ke Supabase (${res.statusCode}): ${res.body}';
    } catch (e) {
      return 'Error jaringan Supabase: $e';
    }
  }

  /// Fetches all conversations involving [userId] (as buyer or owner)
  /// from `public.chat_messages` and groups them into [ChatConversationModel].
  static Future<List<ChatConversationModel>?> fetchConversationsForUser(
    String userId,
  ) async {
    if (!SupabaseConfig.isConfigured ||
        SupabaseConfig.accessToken == null ||
        userId.isEmpty) {
      return null;
    }
    try {
      final res = await http
          .get(
            Uri.parse(
              '${SupabaseConfig.url}/rest/v1/chat_messages'
              '?or=(buyer_id.eq.$userId,owner_id.eq.$userId)'
              '&order=created_at.asc',
            ),
            headers: _headers(),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final rows = jsonDecode(res.body) as List;
      final Map<String, ChatConversationModel> byConvId = {};

      for (final raw in rows) {
        final row = raw as Map<String, dynamic>;
        final convId = (row['conversation_id'] ?? '').toString();
        if (convId.isEmpty) continue;
        final msg = ChatMessageModel.fromSupabaseJson(row);
        final existing = byConvId[convId];
        if (existing == null) {
          byConvId[convId] = ChatConversationModel(
            id: convId,
            kontrakanId: (row['kontrakan_id'] ?? '').toString(),
            kontrakanTitle: (row['kontrakan_title'] ?? '').toString(),
            buyerId: (row['buyer_id'] ?? '').toString(),
            buyerName: (row['buyer_name'] ?? 'Pembeli').toString(),
            buyerPhone: (row['buyer_phone'] ?? '').toString(),
            ownerId: (row['owner_id'] ?? '').toString(),
            ownerName: (row['owner_name'] ?? 'Pemilik').toString(),
            ownerPhone: (row['owner_phone'] ?? '').toString(),
            messages: [msg],
          );
        } else {
          existing.messages.add(msg);
        }
      }

      final result = byConvId.values.toList();
      result.sort((a, b) {
        final ta = a.lastMessage?.timestamp ?? DateTime.fromMillisecondsSinceEpoch(0);
        final tb = b.lastMessage?.timestamp ?? DateTime.fromMillisecondsSinceEpoch(0);
        return tb.compareTo(ta);
      });
      return result;
    } catch (_) {
      return null;
    }
  }

  static Future<List<ChatMessageModel>?> fetchMessages(
    String conversationId,
  ) async {
    if (!SupabaseConfig.isConfigured || SupabaseConfig.accessToken == null) {
      return null;
    }
    try {
      final res = await http.get(
        Uri.parse(
          '${SupabaseConfig.url}/rest/v1/chat_messages?conversation_id=eq.$conversationId&order=created_at.asc',
        ),
        headers: _headers(),
      );
      if (res.statusCode != 200) return null;
      final list = jsonDecode(res.body) as List;
      return list
          .map(
            (e) => ChatMessageModel.fromSupabaseJson(e as Map<String, dynamic>),
          )
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<bool> sendMessage({
    required ChatConversationModel conversation,
    required ChatMessageModel message,
  }) async {
    if (!SupabaseConfig.isConfigured || SupabaseConfig.accessToken == null) {
      return false;
    }
    try {
      final res = await http.post(
        Uri.parse('${SupabaseConfig.url}/rest/v1/chat_messages'),
        headers: _headers(contentType: 'application/json'),
        body: jsonEncode({
          'id': message.id,
          'conversation_id': conversation.id,
          'kontrakan_id': conversation.kontrakanId,
          'kontrakan_title': conversation.kontrakanTitle,
          'buyer_id': conversation.buyerId,
          'buyer_name': conversation.buyerName,
          'buyer_phone': conversation.buyerPhone,
          'owner_id': conversation.ownerId,
          'owner_name': conversation.ownerName,
          'owner_phone': conversation.ownerPhone,
          'sender_id': message.senderId,
          'sender_name': message.senderName,
          'sender_role': message.senderRole.name,
          'message': message.text,
          'is_read': false,
          'created_at': message.timestamp.toIso8601String(),
        }),
      );
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }
}
