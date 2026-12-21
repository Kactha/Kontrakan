enum UserRole {
  buyer,
  owner,
}

class UserSession {
  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final String? propertySummary;
  final String? avatarUrl;
  final String? cityArea;
  final String? address;

  const UserSession({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.propertySummary,
    this.avatarUrl,
    this.cityArea,
    this.address,
  });

  String get roleLabel =>
      role == UserRole.buyer ? 'Pembeli / Penyewa' : 'Pemilik Kontrakan';

  UserSession copyWith({
    String? name,
    String? phone,
    String? propertySummary,
    String? avatarUrl,
    String? cityArea,
    String? address,
  }) {
    return UserSession(
      id: id,
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      role: role,
      propertySummary: propertySummary ?? this.propertySummary,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      cityArea: cityArea ?? this.cityArea,
      address: address ?? this.address,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role.name,
        'propertySummary': propertySummary,
        'avatarUrl': avatarUrl,
        'cityArea': cityArea,
        'address': address,
      };

  factory UserSession.fromJson(Map<String, dynamic> json) => UserSession(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        phone: json['phone'] as String,
        role: (json['role'] as String) == 'owner'
            ? UserRole.owner
            : UserRole.buyer,
        propertySummary: json['propertySummary'] as String?,
        avatarUrl: json['avatarUrl'] as String?,
        cityArea: json['cityArea'] as String?,
        address: json['address'] as String?,
      );
}

class RegisteredAccount {
  final String name;
  final String email;
  final String phone;
  final String password;
  final UserRole role;

  const RegisteredAccount({
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    required this.role,
  });

  RegisteredAccount copyWith({
    String? name,
    String? phone,
    String? password,
  }) {
    return RegisteredAccount(
      name: name ?? this.name,
      email: email,
      phone: phone ?? this.phone,
      password: password ?? this.password,
      role: role,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'role': role.name,
      };

  factory RegisteredAccount.fromJson(Map<String, dynamic> json) =>
      RegisteredAccount(
        name: json['name'] as String,
        email: json['email'] as String,
        phone: json['phone'] as String,
        password: json['password'] as String,
        role: (json['role'] as String) == 'owner'
            ? UserRole.owner
            : UserRole.buyer,
      );
}

class OwnerSettingsModel {
  final bool notifySurvey;
  final bool notifyChat;
  final bool autoApproveSurvey;
  final String defaultKeyboxPin;
  final String surveyHours;

  const OwnerSettingsModel({
    this.notifySurvey = true,
    this.notifyChat = true,
    this.autoApproveSurvey = false,
    this.defaultKeyboxPin = 'PIN-8821',
    this.surveyHours = '08:00 - 20:00 WIB',
  });

  OwnerSettingsModel copyWith({
    bool? notifySurvey,
    bool? notifyChat,
    bool? autoApproveSurvey,
    String? defaultKeyboxPin,
    String? surveyHours,
  }) {
    return OwnerSettingsModel(
      notifySurvey: notifySurvey ?? this.notifySurvey,
      notifyChat: notifyChat ?? this.notifyChat,
      autoApproveSurvey: autoApproveSurvey ?? this.autoApproveSurvey,
      defaultKeyboxPin: defaultKeyboxPin ?? this.defaultKeyboxPin,
      surveyHours: surveyHours ?? this.surveyHours,
    );
  }

  Map<String, dynamic> toJson() => {
        'notifySurvey': notifySurvey,
        'notifyChat': notifyChat,
        'autoApproveSurvey': autoApproveSurvey,
        'defaultKeyboxPin': defaultKeyboxPin,
        'surveyHours': surveyHours,
      };

  factory OwnerSettingsModel.fromJson(Map<String, dynamic> json) =>
      OwnerSettingsModel(
        notifySurvey: (json['notifySurvey'] as bool?) ?? true,
        notifyChat: (json['notifyChat'] as bool?) ?? true,
        autoApproveSurvey: (json['autoApproveSurvey'] as bool?) ?? false,
        defaultKeyboxPin: (json['defaultKeyboxPin'] as String?) ?? 'PIN-8821',
        surveyHours: (json['surveyHours'] as String?) ?? '08:00 - 20:00 WIB',
      );
}
