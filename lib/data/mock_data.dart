import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import '../config/supabase_config.dart';
import '../models/auth_session.dart';
import '../models/chat_model.dart';
import '../models/kontrakan_model.dart';
import '../services/supabase_service.dart';
import '../utils/web_actions.dart';

class MockData {
  static final ValueNotifier<int> version = ValueNotifier<int>(0);
  static String selectedArea = 'Semua Wilayah';
  static Set<String> bookmarkedIds = {};
  static UserSession? currentSession;
  static List<RegisteredAccount> registeredAccounts = [];
  static OwnerSettingsModel ownerSettings = const OwnerSettingsModel();
  static List<ChatConversationModel> chatConversations = _defaultConversations();

  static List<ChatConversationModel> _defaultConversations() => [];

  static int totalUnreadChatsFor(UserRole role) {
    return chatConversations.fold<int>(
      0,
      (sum, c) => sum + c.unreadCountFor(role),
    );
  }

  static ChatConversationModel getOrCreateConversation({
    required KontrakanModel kontrakan,
    required UserSession buyerSession,
  }) {
    final existingIdx = chatConversations.indexWhere(
      (c) => c.kontrakanId == kontrakan.id && c.buyerId == buyerSession.id,
    );
    if (existingIdx != -1) {
      return chatConversations[existingIdx];
    }
    final resolvedOwnerId = (kontrakan.ownerId != null &&
            kontrakan.ownerId!.isNotEmpty)
        ? kontrakan.ownerId!
        : 'owner-${kontrakan.ownerName.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}';
    final conv = ChatConversationModel(
      id: 'conv-${kontrakan.id}-${buyerSession.id}',
      kontrakanId: kontrakan.id,
      kontrakanTitle: kontrakan.title,
      buyerId: buyerSession.id,
      buyerName: buyerSession.name,
      buyerPhone: buyerSession.phone,
      ownerId: resolvedOwnerId,
      ownerName: kontrakan.ownerName,
      ownerPhone: kontrakan.ownerPhone,
      messages: [],
    );
    chatConversations.insert(0, conv);
    notifyChanged();
    return conv;
  }

  /// Strictly returns only conversations where [session] is a participant
  /// (as buyer or owner), so two accounts never see each other's chats.
  static List<ChatConversationModel> conversationsFor(UserSession session) {
    if (isDemoEmail(session.email)) return chatConversations;
    return chatConversations
        .where((c) => c.buyerId == session.id || c.ownerId == session.id)
        .toList();
  }

  /// Syncs all chat conversations for [session] from Supabase `chat_messages`.
  static Future<bool> syncChatsFromSupabase(UserSession session) async {
    if (!SupabaseConfig.isConfigured || SupabaseConfig.accessToken == null) {
      return false;
    }
    final remoteConvs = await SupabaseService.fetchConversationsForUser(
      session.id,
    );
    if (remoteConvs == null) return false;

    final remoteById = {for (final c in remoteConvs) c.id: c};
    final merged = <ChatConversationModel>[...remoteConvs];
    for (final local in chatConversations) {
      final isParticipant =
          local.buyerId == session.id || local.ownerId == session.id;
      if (isParticipant && !remoteById.containsKey(local.id)) {
        merged.add(local);
      }
    }
    chatConversations = merged;
    notifyChanged();
    return true;
  }

  static void resetLocalData() {
    removeStorage(_kAccountsKey);
    removeStorage(_kKontrakanKey);
    removeStorage(_kSurveysKey);
    removeStorage(_kHoldsKey);
    removeStorage(_kBookmarksKey);
    removeStorage(_kRoommatesKey);
    removeStorage(_kOperKey);
    removeStorage(_kOwnerSettingsKey);
    removeStorage(_kChatsKey);
    registeredAccounts = [];
    bookmarkedIds = {};
    ownerSettings = const OwnerSettingsModel();
    chatConversations = _defaultConversations();
    notifyChanged(persist: false);
  }

  static const List<String> campusAreas = [
    'Semua Wilayah',
    'Bandung (ITB, Unpad, Dago)',
    'Depok (Kampus UI & Gunadarma)',
    'Jakarta Timur (Rawamangun)',
    'Yogyakarta (UGM & UNY)',
    'Surabaya (Kampus ITS & Unair)',
  ];

  static const Map<String, LatLng> areaCenters = {
    'Semua Wilayah': LatLng(-6.8875, 107.6145),
    'Bandung (ITB, Unpad, Dago)': LatLng(-6.8875, 107.6145),
    'Depok (Kampus UI & Gunadarma)': LatLng(-6.3645, 106.8287),
    'Jakarta Timur (Rawamangun)': LatLng(-6.1950, 106.8850),
    'Yogyakarta (UGM & UNY)': LatLng(-7.7713, 110.3775),
    'Surabaya (Kampus ITS & Unair)': LatLng(-7.2819, 112.7953),
  };

  static List<String> get availableCampusAreas {
    final areas = <String>[...campusAreas];
    for (final k in kontrakanList) {
      final a = k.cityArea.trim();
      if (a.isNotEmpty && !areas.contains(a)) {
        areas.add(a);
      }
    }
    return areas;
  }

  static List<KontrakanModel> get filteredByAreaKontrakan {
    if (selectedArea == 'Semua Wilayah') return kontrakanList;
    return kontrakanList.where((k) => k.cityArea == selectedArea).toList();
  }

  static void notifyChanged({bool persist = true}) {
    version.value++;
    if (persist) saveToStorage();
  }

  static bool isDemoUnit(KontrakanModel k) {
    if (RegExp(r'^k[1-9]$').hasMatch(k.id)) return true;
    if (k.ownerId == demoOwnerId) return true;
    if (k.ownerId != null && k.ownerId!.startsWith('catalog-owner-')) {
      return true;
    }
    return false;
  }

  /// Syncs uploaded units from Supabase into [kontrakanList] so buyers always
  /// see ONLY real units published by sellers (no demo units).
  static Future<bool> syncKontrakanFromSupabase() async {
    if (!SupabaseConfig.isConfigured) return false;
    final remoteList = await SupabaseService.fetchKontrakanList();
    if (remoteList == null) return false;

    final remoteById = {for (final k in remoteList) k.id: k};
    final localUploaded = <KontrakanModel>[];
    for (final local in kontrakanList) {
      if (isDemoUnit(local)) continue;
      if (remoteById.containsKey(local.id)) continue;
      if (local.ownerId != null && local.ownerId!.isNotEmpty) {
        localUploaded.add(local);
      }
    }
    kontrakanList = [...remoteList, ...localUploaded];
    notifyChanged();
    return true;
  }

  static const _kSessionKey = 'sahlu_session_v1';
  static const _kAccountsKey = 'sahlu_accounts_v1';
  static const _kKontrakanKey = 'sahlu_kontrakan_v1';
  static const _kSurveysKey = 'sahlu_surveys_v1';
  static const _kHoldsKey = 'sahlu_holds_v1';
  static const _kBookmarksKey = 'sahlu_bookmarks_v1';
  static const _kRoommatesKey = 'sahlu_roommates_v1';
  static const _kOperKey = 'sahlu_oper_v1';
  static const _kOwnerSettingsKey = 'sahlu_owner_settings_v1';
  static const _kChatsKey = 'sahlu_chats_v1';
  static const _kProfileKey = 'sahlu_profile_v1';

  static const String demoOwnerId = 'demo-owner-somad';
  static const String demoBuyerId = 'demo-buyer-rian';

  static bool isDemoEmail(String? email) {
    final normalized = email?.trim().toLowerCase() ?? '';
    return normalized == 'penyewa@sahlu.id' || normalized == 'pemilik@sahlu.id';
  }

  /// Generates a stable, deterministic local ID for a given [role] and [email].
  /// (Never uses String.hashCode, which can vary across runs.)
  static String deterministicAccountId(UserRole role, String email) {
    final normalized = email.trim().toLowerCase();
    if (normalized == 'pemilik@sahlu.id') return demoOwnerId;
    if (normalized == 'penyewa@sahlu.id') return demoBuyerId;
    final slug = normalized.replaceAll(RegExp(r'[^a-z0-9]'), '_');
    return '${role.name}-$slug';
  }

  /// Strictly returns ONLY units owned by [session] (`k.ownerId == session.id`).
  /// Demo owner ONLY sees demo owner's units (`demo-owner-somad`).
  /// Any other owner ONLY sees units uploaded by that exact account.
  static List<KontrakanModel> unitsForOwner(UserSession session) {
    return kontrakanList
        .where((k) => k.ownerId != null && k.ownerId == session.id)
        .toList();
  }

  /// Returns only surveys targeting units owned by [session].
  static List<SurveyBookingModel> surveysForOwner(UserSession session) {
    final ownedIds = unitsForOwner(session).map((k) => k.id).toSet();
    if (ownedIds.isEmpty) return const [];
    return mySurveys.where((s) => ownedIds.contains(s.kontrakanId)).toList();
  }

  /// Loads a previously saved per-account profile for [email], if any.
  static UserSession? loadSavedProfile(String email) {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    final suffix = normalized.replaceAll(RegExp(r'[^a-z0-9]'), '_');
    final raw = readStorage('${_kProfileKey}_$suffix');
    if (raw == null || raw.isEmpty) return null;
    try {
      return UserSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static String _accountSuffix(UserSession? session) {
    final email = session?.email.trim().toLowerCase() ?? '';
    if (email.isEmpty) return 'guest';
    return email.replaceAll(RegExp(r'[^a-z0-9]'), '_');
  }

  static String _scopedKey(String base, UserSession? session) =>
      '${base}_${_accountSuffix(session)}';

  static List<SurveyBookingModel> _defaultDemoSurveys() => [];

  static List<HoldBookingModel> _defaultDemoHolds() => [];

  static void saveSession(UserSession? session) {
    // Save outgoing account's history before switching
    if (currentSession != null) {
      saveToStorage();
    }
    currentSession = session;
    if (session == null) {
      removeSessionStorage(_kSessionKey);
      selectedArea = 'Semua Wilayah';
      mySurveys = [];
      myHolds = [];
      bookmarkedIds = {};
      ownerSettings = const OwnerSettingsModel();
      chatConversations = [];
    } else {
      selectedArea = 'Semua Wilayah';
      writeSessionStorage(_kSessionKey, jsonEncode(session.toJson()));
      writeStorage(
        _scopedKey(_kProfileKey, session),
        jsonEncode(session.toJson()),
      );
      _loadAccountHistory(session);
    }
    notifyChanged(persist: false);
  }

  static void _loadAccountHistory(UserSession session) {
    final isDemo = isDemoEmail(session.email);

    final surveysRaw = readStorage(_scopedKey(_kSurveysKey, session));
    if (surveysRaw != null && surveysRaw.isNotEmpty) {
      try {
        mySurveys = (jsonDecode(surveysRaw) as List)
            .map((e) => SurveyBookingModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        mySurveys = isDemo ? _defaultDemoSurveys() : [];
      }
    } else {
      mySurveys = isDemo ? _defaultDemoSurveys() : [];
    }

    final holdsRaw = readStorage(_scopedKey(_kHoldsKey, session));
    if (holdsRaw != null && holdsRaw.isNotEmpty) {
      try {
        myHolds = (jsonDecode(holdsRaw) as List)
            .map((e) => HoldBookingModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        myHolds = isDemo ? _defaultDemoHolds() : [];
      }
    } else {
      myHolds = isDemo ? _defaultDemoHolds() : [];
    }

    final bookmarksRaw = readStorage(_scopedKey(_kBookmarksKey, session));
    if (bookmarksRaw != null && bookmarksRaw.isNotEmpty) {
      try {
        bookmarkedIds = Set<String>.from(jsonDecode(bookmarksRaw) as List);
      } catch (_) {
        bookmarkedIds = {};
      }
    } else {
      bookmarkedIds = {};
    }

    final settingsRaw = readStorage(_scopedKey(_kOwnerSettingsKey, session));
    if (settingsRaw != null && settingsRaw.isNotEmpty) {
      try {
        ownerSettings = OwnerSettingsModel.fromJson(
          jsonDecode(settingsRaw) as Map<String, dynamic>,
        );
      } catch (_) {
        ownerSettings = const OwnerSettingsModel();
      }
    } else {
      ownerSettings = const OwnerSettingsModel();
    }

    final chatsRaw = readStorage(_scopedKey(_kChatsKey, session));
    if (chatsRaw != null && chatsRaw.isNotEmpty) {
      try {
        chatConversations = (jsonDecode(chatsRaw) as List)
            .map((e) => ChatConversationModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        chatConversations = isDemo ? _defaultConversations() : [];
      }
    } else {
      chatConversations = isDemo ? _defaultConversations() : [];
    }
  }

  static void saveToStorage() {
    writeStorage(
      _kAccountsKey,
      jsonEncode(registeredAccounts.map((e) => e.toJson()).toList()),
    );
    writeStorage(
      _kKontrakanKey,
      jsonEncode(kontrakanList.map((e) => e.toJson()).toList()),
    );
    writeStorage(
      _kRoommatesKey,
      jsonEncode(roommatePosts.map((e) => e.toJson()).toList()),
    );
    writeStorage(
      _kOperKey,
      jsonEncode(operKontrakList.map((e) => e.toJson()).toList()),
    );

    final session = currentSession;
    if (session != null) {
      writeStorage(
        _scopedKey(_kSurveysKey, session),
        jsonEncode(mySurveys.map((e) => e.toJson()).toList()),
      );
      writeStorage(
        _scopedKey(_kHoldsKey, session),
        jsonEncode(myHolds.map((e) => e.toJson()).toList()),
      );
      writeStorage(
        _scopedKey(_kBookmarksKey, session),
        jsonEncode(bookmarkedIds.toList()),
      );
      writeStorage(
        _scopedKey(_kOwnerSettingsKey, session),
        jsonEncode(ownerSettings.toJson()),
      );
      writeStorage(
        _scopedKey(_kChatsKey, session),
        jsonEncode(chatConversations.map((e) => e.toJson()).toList()),
      );
    }
  }

  static void loadFromStorage() {
    try {
      final sessionRaw = readSessionStorage(_kSessionKey);
      if (sessionRaw != null && sessionRaw.isNotEmpty) {
        currentSession =
            UserSession.fromJson(jsonDecode(sessionRaw) as Map<String, dynamic>);
      }
    } catch (_) {}

    try {
      final accountsRaw = readStorage(_kAccountsKey);
      if (accountsRaw != null && accountsRaw.isNotEmpty) {
        registeredAccounts = (jsonDecode(accountsRaw) as List)
            .map((e) => RegisteredAccount.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}

    try {
      final kontrakanRaw = readStorage(_kKontrakanKey);
      if (kontrakanRaw != null && kontrakanRaw.isNotEmpty) {
        final loaded = (jsonDecode(kontrakanRaw) as List)
            .map((e) => KontrakanModel.fromJson(e as Map<String, dynamic>))
            .toList();
        // Strip all legacy/demo units so only real seller-uploaded units remain
        kontrakanList = loaded
            .where((k) => !isDemoUnit(k) && (k.ownerId?.isNotEmpty ?? false))
            .toList();
      }
    } catch (_) {}

    try {
      final rmRaw = readStorage(_kRoommatesKey);
      if (rmRaw != null && rmRaw.isNotEmpty) {
        roommatePosts = (jsonDecode(rmRaw) as List)
            .map((e) => RoommatePostModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}

    try {
      final operRaw = readStorage(_kOperKey);
      if (operRaw != null && operRaw.isNotEmpty) {
        operKontrakList = (jsonDecode(operRaw) as List)
            .map((e) => OperKontrakModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}

    if (currentSession != null) {
      _loadAccountHistory(currentSession!);
    } else {
      mySurveys = [];
      myHolds = [];
      bookmarkedIds = {};
      ownerSettings = const OwnerSettingsModel();
      chatConversations = [];
    }
  }

  static List<KontrakanModel> kontrakanList = [];

  static List<SurveyBookingModel> mySurveys = [];

  static List<HoldBookingModel> myHolds = [];

  static List<RoommatePostModel> roommatePosts = [];

  static List<OperKontrakModel> operKontrakList = [];
}
