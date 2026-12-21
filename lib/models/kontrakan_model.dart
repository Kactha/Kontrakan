enum UnitStatus {
  tersedia,
  sedangDisurvei,
  penuh,
}

enum PetakType {
  tigaSekat,
  duaSekat,
  paviliun,
  kamarMandiLuar,
}

class KontrakanModel {
  final String id;
  final String? ownerId;
  final String title;
  final String ownerName;
  final String ownerPhone;
  final String cityArea;
  final String address;
  final String gangName;
  final String distanceToCampus;
  final int monthlyPrice;
  final int estimatedElectricity;
  final int waterFee;
  final int rtTrashFee;
  final int depositFee;
  final UnitStatus status;
  final String statusNote;
  final PetakType petakType;
  final int electricityWatt;
  final String waterSource;
  final bool isMotorAccessible;
  final bool isCarAccessible;
  final bool isFloodFree;
  final bool canMonthly;
  final bool canSplitBill;
  final bool isOperKontrak;
  final double rating;
  final int reviewCount;
  final List<String> imageUrls;
  final List<String> facilities;
  final String description;
  final double latitude;
  final double longitude;
  final String checkInInstruction;
  final List<ReviewModel> reviews;

  const KontrakanModel({
    required this.id,
    this.ownerId,
    required this.title,
    required this.ownerName,
    required this.ownerPhone,
    this.cityArea = 'Bandung (ITB, Unpad, Dago)',
    required this.address,
    required this.gangName,
    required this.distanceToCampus,
    required this.monthlyPrice,
    this.estimatedElectricity = 120000,
    this.waterFee = 35000,
    this.rtTrashFee = 25000,
    this.depositFee = 200000,
    required this.status,
    required this.statusNote,
    required this.petakType,
    required this.electricityWatt,
    required this.waterSource,
    this.isMotorAccessible = true,
    this.isCarAccessible = false,
    this.isFloodFree = true,
    this.canMonthly = true,
    this.canSplitBill = true,
    this.isOperKontrak = false,
    required this.rating,
    required this.reviewCount,
    required this.imageUrls,
    required this.facilities,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.checkInInstruction,
    required this.reviews,
  });

  int get totalEstimatedMonthly =>
      monthlyPrice + estimatedElectricity + waterFee + rtTrashFee;

  String get petakTypeLabel {
    switch (petakType) {
      case PetakType.tigaSekat:
        return 'Petak 3 Sekat (Tamu, Tidur, Dapur+KM)';
      case PetakType.duaSekat:
        return 'Petak 2 Sekat (Studio Lebar)';
      case PetakType.paviliun:
        return 'Paviliun Mandiri';
      case PetakType.kamarMandiLuar:
        return 'Petak Hemat (KM Luar)';
    }
  }

  KontrakanModel copyWith({
    String? ownerId,
    String? title,
    String? ownerName,
    String? ownerPhone,
    String? cityArea,
    String? address,
    String? gangName,
    String? distanceToCampus,
    int? monthlyPrice,
    int? estimatedElectricity,
    int? waterFee,
    int? rtTrashFee,
    int? depositFee,
    UnitStatus? status,
    String? statusNote,
    PetakType? petakType,
    bool? isCarAccessible,
    bool? canMonthly,
    bool? canSplitBill,
    String? description,
    List<String>? imageUrls,
    List<String>? facilities,
    double? latitude,
    double? longitude,
  }) {
    return KontrakanModel(
      id: id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      ownerName: ownerName ?? this.ownerName,
      ownerPhone: ownerPhone ?? this.ownerPhone,
      cityArea: cityArea ?? this.cityArea,
      address: address ?? this.address,
      gangName: gangName ?? this.gangName,
      distanceToCampus: distanceToCampus ?? this.distanceToCampus,
      monthlyPrice: monthlyPrice ?? this.monthlyPrice,
      estimatedElectricity: estimatedElectricity ?? this.estimatedElectricity,
      waterFee: waterFee ?? this.waterFee,
      rtTrashFee: rtTrashFee ?? this.rtTrashFee,
      depositFee: depositFee ?? this.depositFee,
      status: status ?? this.status,
      statusNote: statusNote ?? this.statusNote,
      petakType: petakType ?? this.petakType,
      electricityWatt: electricityWatt,
      waterSource: waterSource,
      isMotorAccessible: isMotorAccessible,
      isCarAccessible: isCarAccessible ?? this.isCarAccessible,
      isFloodFree: isFloodFree,
      canMonthly: canMonthly ?? this.canMonthly,
      canSplitBill: canSplitBill ?? this.canSplitBill,
      isOperKontrak: isOperKontrak,
      rating: rating,
      reviewCount: reviewCount,
      imageUrls: imageUrls ?? this.imageUrls,
      facilities: facilities ?? this.facilities,
      description: description ?? this.description,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      checkInInstruction: checkInInstruction,
      reviews: reviews,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ownerId': ownerId,
        'title': title,
        'ownerName': ownerName,
        'ownerPhone': ownerPhone,
        'cityArea': cityArea,
        'address': address,
        'gangName': gangName,
        'distanceToCampus': distanceToCampus,
        'monthlyPrice': monthlyPrice,
        'estimatedElectricity': estimatedElectricity,
        'waterFee': waterFee,
        'rtTrashFee': rtTrashFee,
        'depositFee': depositFee,
        'status': status.name,
        'statusNote': statusNote,
        'petakType': petakType.name,
        'electricityWatt': electricityWatt,
        'waterSource': waterSource,
        'isMotorAccessible': isMotorAccessible,
        'isCarAccessible': isCarAccessible,
        'isFloodFree': isFloodFree,
        'canMonthly': canMonthly,
        'canSplitBill': canSplitBill,
        'isOperKontrak': isOperKontrak,
        'rating': rating,
        'reviewCount': reviewCount,
        'imageUrls': imageUrls,
        'facilities': facilities,
        'description': description,
        'latitude': latitude,
        'longitude': longitude,
        'checkInInstruction': checkInInstruction,
        'reviews': reviews.map((r) => r.toJson()).toList(),
      };

  factory KontrakanModel.fromJson(Map<String, dynamic> json) => KontrakanModel(
        id: json['id'] as String,
        ownerId: json['ownerId'] as String?,
        title: json['title'] as String,
        ownerName: json['ownerName'] as String,
        ownerPhone: json['ownerPhone'] as String,
        cityArea:
            (json['cityArea'] as String?) ?? 'Bandung (ITB, Unpad, Dago)',
        address: json['address'] as String,
        gangName: json['gangName'] as String,
        distanceToCampus: json['distanceToCampus'] as String,
        monthlyPrice: json['monthlyPrice'] as int,
        estimatedElectricity: (json['estimatedElectricity'] as int?) ?? 120000,
        waterFee: (json['waterFee'] as int?) ?? 35000,
        rtTrashFee: (json['rtTrashFee'] as int?) ?? 25000,
        depositFee: (json['depositFee'] as int?) ?? 200000,
        status: UnitStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => UnitStatus.tersedia,
        ),
        statusNote: json['statusNote'] as String,
        petakType: PetakType.values.firstWhere(
          (e) => e.name == json['petakType'],
          orElse: () => PetakType.tigaSekat,
        ),
        electricityWatt: (json['electricityWatt'] as int?) ?? 900,
        waterSource: json['waterSource'] as String,
        isMotorAccessible: (json['isMotorAccessible'] as bool?) ?? true,
        isCarAccessible: (json['isCarAccessible'] as bool?) ?? false,
        isFloodFree: (json['isFloodFree'] as bool?) ?? true,
        canMonthly: (json['canMonthly'] as bool?) ?? true,
        canSplitBill: (json['canSplitBill'] as bool?) ?? true,
        isOperKontrak: (json['isOperKontrak'] as bool?) ?? false,
        rating: (json['rating'] as num).toDouble(),
        reviewCount: json['reviewCount'] as int,
        imageUrls: List<String>.from(json['imageUrls'] as List),
        facilities: List<String>.from(json['facilities'] as List),
        description: json['description'] as String,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        checkInInstruction: json['checkInInstruction'] as String,
        reviews: (json['reviews'] as List)
            .map((e) => ReviewModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  factory KontrakanModel.fromSupabaseJson(Map<String, dynamic> json) {
    final rawImages = json['image_urls'];
    final rawFacilities = json['facilities'];
    return KontrakanModel(
      id: (json['id'] ?? '').toString(),
      ownerId: json['owner_id']?.toString(),
      title: (json['title'] ?? '').toString(),
      ownerName: (json['owner_name'] ?? '').toString(),
      ownerPhone: (json['owner_phone'] ?? '').toString(),
      cityArea: (json['city_area'] ?? 'Bandung (ITB, Unpad, Dago)').toString(),
      address: (json['address'] ?? '').toString(),
      gangName: (json['gang_name'] ?? '').toString(),
      distanceToCampus: (json['distance_to_campus'] ?? '').toString(),
      monthlyPrice: (json['monthly_price'] as num?)?.toInt() ?? 0,
      estimatedElectricity:
          (json['estimated_electricity'] as num?)?.toInt() ?? 120000,
      waterFee: (json['water_fee'] as num?)?.toInt() ?? 35000,
      rtTrashFee: (json['rt_trash_fee'] as num?)?.toInt() ?? 25000,
      depositFee: (json['deposit_fee'] as num?)?.toInt() ?? 200000,
      status: UnitStatus.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => UnitStatus.tersedia,
      ),
      statusNote: (json['status_note'] ?? 'Tersedia Siap Huni').toString(),
      petakType: PetakType.values.firstWhere(
        (e) => e.name == json['petak_type'],
        orElse: () => PetakType.tigaSekat,
      ),
      electricityWatt: (json['electricity_watt'] as num?)?.toInt() ?? 1300,
      waterSource:
          (json['water_source'] ?? 'Air Bersih Lancar 24 Jam').toString(),
      isMotorAccessible: (json['is_motor_accessible'] as bool?) ?? true,
      isCarAccessible: (json['is_car_accessible'] as bool?) ?? false,
      isFloodFree: (json['is_flood_free'] as bool?) ?? true,
      canMonthly: (json['can_monthly'] as bool?) ?? true,
      canSplitBill: (json['can_split_bill'] as bool?) ?? true,
      isOperKontrak: (json['is_oper_kontrak'] as bool?) ?? false,
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
      reviewCount: (json['review_count'] as num?)?.toInt() ?? 0,
      imageUrls: rawImages is List
          ? rawImages.map((e) => e.toString()).toList()
          : const [],
      facilities: rawFacilities is List
          ? rawFacilities.map((e) => e.toString()).toList()
          : const [],
      description: (json['description'] ?? '').toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? -6.8875,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 107.6145,
      checkInInstruction: (json['check_in_instruction'] ?? '').toString(),
      reviews: const [],
    );
  }
}

class ReviewModel {
  final String authorName;
  final String role;
  final double rating;
  final String date;
  final String comment;
  final String highlight;

  const ReviewModel({
    required this.authorName,
    required this.role,
    required this.rating,
    required this.date,
    required this.comment,
    required this.highlight,
  });

  Map<String, dynamic> toJson() => {
        'authorName': authorName,
        'role': role,
        'rating': rating,
        'date': date,
        'comment': comment,
        'highlight': highlight,
      };

  factory ReviewModel.fromJson(Map<String, dynamic> json) => ReviewModel(
        authorName: json['authorName'] as String,
        role: json['role'] as String,
        rating: (json['rating'] as num).toDouble(),
        date: json['date'] as String,
        comment: json['comment'] as String,
        highlight: json['highlight'] as String,
      );
}

class SurveyBookingModel {
  final String id;
  final String kontrakanId;
  final String kontrakanTitle;
  final String gangName;
  final DateTime surveyDate;
  final String timeSlot;
  final String notes;
  final String surveyType;
  final String status;
  final String ownerPhone;
  final String buyerName;
  final String buyerPhone;
  final String? keyboxPin;

  SurveyBookingModel({
    required this.id,
    required this.kontrakanId,
    required this.kontrakanTitle,
    required this.gangName,
    required this.surveyDate,
    required this.timeSlot,
    required this.notes,
    required this.surveyType,
    this.status = 'Menunggu Konfirmasi',
    required this.ownerPhone,
    this.buyerName = 'Rian Pratama',
    this.buyerPhone = '081234567890',
    this.keyboxPin,
  });

  SurveyBookingModel copyWith({
    DateTime? surveyDate,
    String? timeSlot,
    String? status,
    String? keyboxPin,
  }) {
    return SurveyBookingModel(
      id: id,
      kontrakanId: kontrakanId,
      kontrakanTitle: kontrakanTitle,
      gangName: gangName,
      surveyDate: surveyDate ?? this.surveyDate,
      timeSlot: timeSlot ?? this.timeSlot,
      notes: notes,
      surveyType: surveyType,
      status: status ?? this.status,
      ownerPhone: ownerPhone,
      buyerName: buyerName,
      buyerPhone: buyerPhone,
      keyboxPin: keyboxPin ?? this.keyboxPin,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'kontrakanId': kontrakanId,
        'kontrakanTitle': kontrakanTitle,
        'gangName': gangName,
        'surveyDate': surveyDate.toIso8601String(),
        'timeSlot': timeSlot,
        'notes': notes,
        'surveyType': surveyType,
        'status': status,
        'ownerPhone': ownerPhone,
        'buyerName': buyerName,
        'buyerPhone': buyerPhone,
        'keyboxPin': keyboxPin,
      };

  factory SurveyBookingModel.fromJson(Map<String, dynamic> json) =>
      SurveyBookingModel(
        id: json['id'] as String,
        kontrakanId: json['kontrakanId'] as String,
        kontrakanTitle: json['kontrakanTitle'] as String,
        gangName: json['gangName'] as String,
        surveyDate: DateTime.parse(json['surveyDate'] as String),
        timeSlot: json['timeSlot'] as String,
        notes: json['notes'] as String,
        surveyType: json['surveyType'] as String,
        status: json['status'] as String,
        ownerPhone: json['ownerPhone'] as String,
        buyerName: (json['buyerName'] as String?) ?? 'Rian Pratama',
        buyerPhone: (json['buyerPhone'] as String?) ?? '081234567890',
        keyboxPin: json['keyboxPin'] as String?,
      );
}

class HoldBookingModel {
  final String id;
  final String kontrakanId;
  final String kontrakanTitle;
  final int durationMonths;
  final int totalAmount;
  final int dpAmount;
  final DateTime bookingDate;
  final DateTime holdExpiresAt;
  final bool isSplitBill;
  final int splitWithCount;
  final String paymentStatus;
  final String selfCheckInCode;

  HoldBookingModel({
    required this.id,
    required this.kontrakanId,
    required this.kontrakanTitle,
    required this.durationMonths,
    required this.totalAmount,
    required this.dpAmount,
    required this.bookingDate,
    required this.holdExpiresAt,
    required this.isSplitBill,
    required this.splitWithCount,
    this.paymentStatus = 'DP Terverifikasi (Unit Dikunci 24 Jam)',
    required this.selfCheckInCode,
  });

  bool get isFullyPaid => paymentStatus.toLowerCase().contains('lunas penuh');

  HoldBookingModel copyWith({
    int? dpAmount,
    String? paymentStatus,
  }) {
    return HoldBookingModel(
      id: id,
      kontrakanId: kontrakanId,
      kontrakanTitle: kontrakanTitle,
      durationMonths: durationMonths,
      totalAmount: totalAmount,
      dpAmount: dpAmount ?? this.dpAmount,
      bookingDate: bookingDate,
      holdExpiresAt: holdExpiresAt,
      isSplitBill: isSplitBill,
      splitWithCount: splitWithCount,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      selfCheckInCode: selfCheckInCode,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'kontrakanId': kontrakanId,
        'kontrakanTitle': kontrakanTitle,
        'durationMonths': durationMonths,
        'totalAmount': totalAmount,
        'dpAmount': dpAmount,
        'bookingDate': bookingDate.toIso8601String(),
        'holdExpiresAt': holdExpiresAt.toIso8601String(),
        'isSplitBill': isSplitBill,
        'splitWithCount': splitWithCount,
        'paymentStatus': paymentStatus,
        'selfCheckInCode': selfCheckInCode,
      };

  factory HoldBookingModel.fromJson(Map<String, dynamic> json) =>
      HoldBookingModel(
        id: json['id'] as String,
        kontrakanId: json['kontrakanId'] as String,
        kontrakanTitle: json['kontrakanTitle'] as String,
        durationMonths: json['durationMonths'] as int,
        totalAmount: json['totalAmount'] as int,
        dpAmount: json['dpAmount'] as int,
        bookingDate: DateTime.parse(json['bookingDate'] as String),
        holdExpiresAt: DateTime.parse(json['holdExpiresAt'] as String),
        isSplitBill: json['isSplitBill'] as bool,
        splitWithCount: json['splitWithCount'] as int,
        paymentStatus: json['paymentStatus'] as String,
        selfCheckInCode: json['selfCheckInCode'] as String,
      );
}

class RoommatePostModel {
  final String id;
  final String kontrakanTitle;
  final String address;
  final String requesterName;
  final String campusMajor;
  final int sharePriceMonthly;
  final int neededCount;
  final String preferences;
  final String userAvatar;
  final String phoneContact;

  RoommatePostModel({
    required this.id,
    required this.kontrakanTitle,
    required this.address,
    required this.requesterName,
    required this.campusMajor,
    required this.sharePriceMonthly,
    required this.neededCount,
    required this.preferences,
    required this.userAvatar,
    required this.phoneContact,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'kontrakanTitle': kontrakanTitle,
        'address': address,
        'requesterName': requesterName,
        'campusMajor': campusMajor,
        'sharePriceMonthly': sharePriceMonthly,
        'neededCount': neededCount,
        'preferences': preferences,
        'userAvatar': userAvatar,
        'phoneContact': phoneContact,
      };

  factory RoommatePostModel.fromJson(Map<String, dynamic> json) =>
      RoommatePostModel(
        id: json['id'] as String,
        kontrakanTitle: json['kontrakanTitle'] as String,
        address: json['address'] as String,
        requesterName: json['requesterName'] as String,
        campusMajor: json['campusMajor'] as String,
        sharePriceMonthly: json['sharePriceMonthly'] as int,
        neededCount: json['neededCount'] as int,
        preferences: json['preferences'] as String,
        userAvatar: json['userAvatar'] as String,
        phoneContact: json['phoneContact'] as String,
      );
}

class OperKontrakModel {
  final String id;
  final String kontrakanTitle;
  final String address;
  final int remainingMonths;
  final int originalPrice;
  final int takeOverPrice;
  final String reason;
  final String includedFurnitures;
  final String currentTenantName;
  final String tenantPhone;
  final bool isOwnerApproved;

  OperKontrakModel({
    required this.id,
    required this.kontrakanTitle,
    required this.address,
    required this.remainingMonths,
    required this.originalPrice,
    required this.takeOverPrice,
    required this.reason,
    required this.includedFurnitures,
    required this.currentTenantName,
    required this.tenantPhone,
    this.isOwnerApproved = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'kontrakanTitle': kontrakanTitle,
        'address': address,
        'remainingMonths': remainingMonths,
        'originalPrice': originalPrice,
        'takeOverPrice': takeOverPrice,
        'reason': reason,
        'includedFurnitures': includedFurnitures,
        'currentTenantName': currentTenantName,
        'tenantPhone': tenantPhone,
        'isOwnerApproved': isOwnerApproved,
      };

  factory OperKontrakModel.fromJson(Map<String, dynamic> json) =>
      OperKontrakModel(
        id: json['id'] as String,
        kontrakanTitle: json['kontrakanTitle'] as String,
        address: json['address'] as String,
        remainingMonths: json['remainingMonths'] as int,
        originalPrice: json['originalPrice'] as int,
        takeOverPrice: json['takeOverPrice'] as int,
        reason: json['reason'] as String,
        includedFurnitures: json['includedFurnitures'] as String,
        currentTenantName: json['currentTenantName'] as String,
        tenantPhone: json['tenantPhone'] as String,
        isOwnerApproved: (json['isOwnerApproved'] as bool?) ?? true,
      );
}
