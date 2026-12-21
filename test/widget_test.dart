import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kontrakan_app/data/mock_data.dart';
import 'package:kontrakan_app/main.dart';
import 'package:kontrakan_app/models/auth_session.dart';
import 'package:kontrakan_app/models/kontrakan_model.dart';
import 'package:kontrakan_app/utils/receipt_pdf_generator.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('id_ID', null);
    HttpOverrides.global = _TestHttpOverrides();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (MethodCall methodCall) async => Directory.systemTemp.path,
        );
  });

  testWidgets('App smoke test and layout verification', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const KontrakInApp());
    await tester.pump(const Duration(milliseconds: 300));

    // Verify separate Login screen appears first
    expect(find.text('KontrakanKita'), findsOneWidget);
    expect(find.text('Pilih Sesi Login'), findsOneWidget);
    expect(find.text('Pembeli / Penyewa'), findsOneWidget);
    expect(find.text('Pemilik Kontrakan'), findsOneWidget);

    // Log in using Demo Pembeli
    await tester.tap(find.text('Isi Akun Demo Pembeli'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Masuk sebagai Pembeli'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Verify buyer home screen and absence of owner switch button
    expect(find.text('KontrakanKita'), findsOneWidget);
    expect(find.text('Mode Pemilik'), findsNothing);
    expect(find.text('Favorit'), findsOneWidget);
    expect(find.text('Lokasi'), findsWidgets);
    expect(find.text('Komunitas'), findsWidgets);
    expect(find.text('Chat'), findsWidgets);
    expect(find.text('Jadwal Saya'), findsWidgets);

    // Tap Chat tab and verify clean empty state (no demo chats)
    await tester.tap(find.text('Chat').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Chat Pemilik'), findsOneWidget);
    expect(find.text('Belum Ada Percakapan'), findsOneWidget);

    // Tap Lokasi tab and confirm KAMPUS UTAMA marker is removed
    await tester.tap(find.text('Lokasi').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Lokasi Kontrakan'), findsOneWidget);
    expect(find.text('KAMPUS UTAMA'), findsNothing);

    // Tap Komunitas and verify forms are available
    await tester.tap(find.text('Komunitas').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Komunitas & Solusi Hemat'), findsOneWidget);
    await tester.tap(find.text('Oper Sisa Kontrak'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Ajukan Oper Kontrak Saya'), findsOneWidget);

    // Tap Jadwal Saya and verify clean empty state (no demo surveys/holds)
    await tester.tap(find.text('Jadwal Saya').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Jadwal & Booking Saya'), findsOneWidget);
    expect(find.text('Petunjuk Gang'), findsNothing);

    // Tap back to Eksplor and confirm no demo units appear
    await tester.tap(find.text('Eksplor').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('KontrakanKita'), findsOneWidget);
    expect(find.text('Kontrakan Petak H. Somad (3 Sekat)'), findsNothing);

    // Logout from Buyer session
    await tester.tap(find.text('Keluar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Pilih Sesi Login'), findsOneWidget);

    // Switch to Owner tab and log in as Pemilik
    await tester.tap(find.text('Pemilik Kontrakan'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Isi Akun Demo Pemilik'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Masuk sebagai Pemilik'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Dashboard Pemilik'), findsOneWidget);
    expect(find.text('Mode Penyewa'), findsNothing);
    expect(find.text('Upload Unit'), findsOneWidget);
    expect(find.text('Permintaan Survei Masuk'), findsOneWidget);

    // Verify Owner Chat tab
    await tester.tap(find.text('Chat').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Pesan Masuk Pembeli'), findsOneWidget);

    // Verify Owner Profil tab
    await tester.tap(find.text('Profil').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Profil Pemilik'), findsOneWidget);
    expect(find.text('Simpan Profil Pemilik'), findsOneWidget);

    // Verify Owner Pengaturan tab & Supabase config card
    await tester.tap(find.text('Pengaturan').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Pengaturan Pemilik'), findsOneWidget);
    expect(find.text('Database Cloud (Supabase)'), findsOneWidget);

    // Logout from Owner session
    final logoutTile = find.text('Keluar dari Sesi Pemilik');
    await tester.ensureVisible(logoutTile);
    await tester.tap(logoutTile);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Pilih Sesi Login'), findsOneWidget);
  });

  test('ReceiptPdfGenerator generates valid PDF bytes', () async {
    final sampleHold = HoldBookingModel(
      id: 'hld-test',
      kontrakanId: 'k1',
      kontrakanTitle: 'Kontrakan Petak H. Somad (3 Sekat)',
      durationMonths: 3,
      totalAmount: 2700000,
      dpAmount: 250000,
      bookingDate: DateTime(2026, 12, 21),
      holdExpiresAt: DateTime(2026, 12, 22),
      isSplitBill: false,
      splitWithCount: 1,
      selfCheckInCode: 'PIN-8821',
    );
    final bytes = await ReceiptPdfGenerator.generateHoldReceipt(sampleHold);
    expect(bytes.length, greaterThan(500));
    final header = String.fromCharCodes(bytes.take(5));
    expect(header, '%PDF-');
  });

  test('AppRoutes enforces auth and role-based protected route guards', () {
    const buyer = UserSession(
      id: 'b1',
      name: 'Pembeli',
      email: 'b@sahlu.id',
      phone: '0812',
      role: UserRole.buyer,
    );
    const owner = UserSession(
      id: 'o1',
      name: 'Pemilik',
      email: 'o@sahlu.id',
      phone: '0813',
      role: UserRole.owner,
    );

    // Unauthenticated users are redirected to /login
    expect(AppRoutes.resolveAuthorizedRoute(AppRoutes.buyer, null), AppRoutes.login);
    expect(AppRoutes.resolveAuthorizedRoute(AppRoutes.owner, null), AppRoutes.login);
    expect(AppRoutes.resolveAuthorizedRoute(AppRoutes.ownerSettings, null), AppRoutes.login);

    // Cross-role access is blocked and redirected to user's own home
    expect(AppRoutes.resolveAuthorizedRoute(AppRoutes.owner, buyer), AppRoutes.buyer);
    expect(AppRoutes.resolveAuthorizedRoute(AppRoutes.ownerSettings, buyer), AppRoutes.buyer);
    expect(AppRoutes.resolveAuthorizedRoute(AppRoutes.buyer, owner), AppRoutes.owner);
    expect(AppRoutes.resolveAuthorizedRoute(AppRoutes.buyerChat, owner), AppRoutes.owner);

    // Authorized routes pass through
    expect(AppRoutes.resolveAuthorizedRoute(AppRoutes.buyer, buyer), AppRoutes.buyer);
    expect(AppRoutes.resolveAuthorizedRoute(AppRoutes.ownerProfile, owner), AppRoutes.ownerProfile);
    expect(AppRoutes.resolveAuthorizedRoute(AppRoutes.login, buyer), AppRoutes.buyer);
    expect(AppRoutes.resolveAuthorizedRoute(AppRoutes.login, owner), AppRoutes.owner);
  });

  test('New accounts start with empty isolated history', () {
    const newBuyer = UserSession(
      id: 'new-1',
      name: 'Akun Baru',
      email: 'baru@example.com',
      phone: '081900001111',
      role: UserRole.buyer,
    );
    MockData.saveSession(newBuyer);
    expect(MockData.mySurveys, isEmpty);
    expect(MockData.myHolds, isEmpty);
    expect(MockData.bookmarkedIds, isEmpty);
    expect(MockData.chatConversations, isEmpty);

    // Demo account also starts completely clean (all demo data cleared)
    const demoBuyer = UserSession(
      id: 'demo-b',
      name: 'Rian Pratama',
      email: 'penyewa@sahlu.id',
      phone: '081234567890',
      role: UserRole.buyer,
    );
    MockData.saveSession(demoBuyer);
    expect(MockData.mySurveys, isEmpty);
    expect(MockData.myHolds, isEmpty);
    expect(MockData.chatConversations, isEmpty);

    // Switching back to the new account stays empty
    MockData.saveSession(newBuyer);
    expect(MockData.mySurveys, isEmpty);
    expect(MockData.myHolds, isEmpty);
    expect(MockData.chatConversations, isEmpty);
    MockData.saveSession(null);
  });

  test('Uploaded unit with image persists and appears on buyer listing', () {
    const dataUrl =
        'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
    final unit = KontrakanModel(
      id: 'k-test-upload',
      ownerId: 'owner-test-1',
      title: 'Kontrakan Baru Uji Upload',
      ownerName: 'Penjual Uji',
      ownerPhone: '08123456789',
      cityArea: 'Depok (Kampus UI & Gunadarma)',
      address: 'Jl. Margonda No. 10',
      gangName: 'Gang Melati',
      distanceToCampus: '300 meter',
      monthlyPrice: 1050000,
      status: UnitStatus.tersedia,
      statusNote: 'Unit Baru Ditambahkan Pemilik',
      petakType: PetakType.tigaSekat,
      electricityWatt: 1300,
      waterSource: 'Air Bersih',
      rating: 5.0,
      reviewCount: 0,
      imageUrls: const [dataUrl],
      facilities: const ['Wi-Fi', 'KM Dalam'],
      description: 'Unit baru dengan foto hasil upload.',
      latitude: -6.3645,
      longitude: 106.8287,
      checkInInstruction: 'Hubungi penjual.',
      reviews: const [],
    );

    MockData.kontrakanList.insert(0, unit);
    MockData.notifyChanged();

    // Buyer default area ('Semua Wilayah') should immediately include the new unit
    expect(MockData.filteredByAreaKontrakan.first.id, 'k-test-upload');
    expect(MockData.filteredByAreaKontrakan.first.imageUrls.first, dataUrl);

    // Reloading from storage keeps the unit & image intact
    MockData.kontrakanList = [];
    MockData.loadFromStorage();
    final reloaded = MockData.kontrakanList.firstWhere(
      (k) => k.id == 'k-test-upload',
    );
    expect(reloaded.title, 'Kontrakan Baru Uji Upload');
    expect(reloaded.ownerId, 'owner-test-1');
    expect(reloaded.imageUrls.first, dataUrl);

    // Cleanup
    MockData.kontrakanList.removeWhere((k) => k.id == 'k-test-upload');
    MockData.notifyChanged();
  });

  test('Each owner account has isolated units, surveys, and chats', () {
    const demoOwner = UserSession(
      id: MockData.demoOwnerId,
      name: 'H. Somad Al-Bantani',
      email: 'pemilik@sahlu.id',
      phone: '081289123456',
      role: UserRole.owner,
    );
    const ownerA = UserSession(
      id: 'owner-owner_a_test_id',
      name: 'Pemilik Baru A',
      email: 'owner.a@test.id',
      phone: '081111111111',
      role: UserRole.owner,
    );
    const ownerB = UserSession(
      id: 'owner-owner_b_test_id',
      name: 'Pemilik Baru B',
      email: 'owner.b@test.id',
      phone: '082222222222',
      role: UserRole.owner,
    );

    // Demo owner also starts completely clean (zero demo units/surveys/chats)
    MockData.saveSession(demoOwner);
    expect(MockData.unitsForOwner(demoOwner), isEmpty);
    expect(MockData.surveysForOwner(demoOwner), isEmpty);
    expect(MockData.chatConversations, isEmpty);

    // Brand-new Owner A starts completely clean (no demo units, surveys, or chats)
    MockData.saveSession(ownerA);
    expect(MockData.unitsForOwner(ownerA), isEmpty);
    expect(MockData.surveysForOwner(ownerA), isEmpty);
    expect(MockData.chatConversations, isEmpty);

    // Owner A uploads a unit
    final unitA = KontrakanModel(
      id: 'k-owner-a-1',
      ownerId: ownerA.id,
      title: 'Kontrakan Khusus Owner A',
      ownerName: ownerA.name,
      ownerPhone: ownerA.phone,
      address: 'Jl. Khusus A No. 1',
      gangName: 'Gang A',
      distanceToCampus: '200m',
      monthlyPrice: 1000000,
      status: UnitStatus.tersedia,
      statusNote: 'Tersedia',
      petakType: PetakType.tigaSekat,
      electricityWatt: 1300,
      waterSource: 'Air Bersih',
      rating: 5.0,
      reviewCount: 0,
      imageUrls: const ['https://example.com/a.jpg'],
      facilities: const ['Wi-Fi'],
      description: 'Unit milik Owner A',
      latitude: -6.8875,
      longitude: 107.6145,
      checkInInstruction: 'Hubungi Owner A',
      reviews: const [],
    );
    MockData.kontrakanList.insert(0, unitA);
    MockData.notifyChanged();

    // Owner A sees only their own unit
    expect(MockData.unitsForOwner(ownerA).map((e) => e.id), ['k-owner-a-1']);

    // Owner B still sees 0 units (isolated from both demo and Owner A)
    MockData.saveSession(ownerB);
    expect(MockData.unitsForOwner(ownerB), isEmpty);
    expect(MockData.surveysForOwner(ownerB), isEmpty);
    expect(MockData.chatConversations, isEmpty);

    // Demo owner does NOT see Owner A's unit either
    MockData.saveSession(demoOwner);
    expect(
      MockData.unitsForOwner(demoOwner).any((e) => e.id == 'k-owner-a-1'),
      isFalse,
    );

    // Buyer listing DOES see Owner A's unit
    expect(
      MockData.filteredByAreaKontrakan.any((e) => e.id == 'k-owner-a-1'),
      isTrue,
    );

    // Cleanup
    MockData.kontrakanList.removeWhere((k) => k.id == 'k-owner-a-1');
    MockData.saveSession(null);
    MockData.notifyChanged();
  });
}

class _TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _FakeHttpClient();
  }
}

class _FakeHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;
  @override
  Duration? connectionTimeout;
  @override
  Duration idleTimeout = const Duration(seconds: 15);
  @override
  int? maxConnectionsPerHost;
  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeHttpClientRequest();

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakeHttpClientRequest();

  @override
  void close({bool force = false}) {}

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientRequest implements HttpClientRequest {
  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = -1;

  @override
  bool persistentConnection = true;

  @override
  Future<HttpClientResponse> close() async => _FakeHttpClientResponse();

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpHeaders implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  static final List<int> _kTransparentImage = <int>[
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
    0x00,
    0x00,
    0x00,
    0x0D,
    0x49,
    0x48,
    0x44,
    0x52,
    0x00,
    0x00,
    0x00,
    0x01,
    0x00,
    0x00,
    0x00,
    0x01,
    0x08,
    0x06,
    0x00,
    0x00,
    0x00,
    0x1F,
    0x15,
    0xC4,
    0x89,
    0x00,
    0x00,
    0x00,
    0x0A,
    0x49,
    0x44,
    0x41,
    0x54,
    0x78,
    0x9C,
    0x63,
    0x00,
    0x01,
    0x00,
    0x00,
    0x05,
    0x00,
    0x01,
    0x0D,
    0x0A,
    0x2D,
    0xB4,
    0x00,
    0x00,
    0x00,
    0x00,
    0x49,
    0x45,
    0x4E,
    0x44,
    0xAE,
    0x42,
    0x60,
    0x82,
  ];

  @override
  int get statusCode => 200;

  @override
  int get contentLength => _kTransparentImage.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_kTransparentImage]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
