// ignore_for_file: non_constant_identifier_names
import 'package:cloud_firestore/cloud_firestore.dart';

// ─── Enums ────────────────────────────────────────────────────────────────────
enum UserRole { user, merchant }
enum BroadcastStatus { active, completed, expired }
enum ResponseStatus  { accepted, rejected, scheduled }
enum ReservationStatus { pending, paymentInitiated, paid, completed, cancelled }

extension UserRoleX on UserRole {
  String get value => name;
  static UserRole from(String? v) =>
      UserRole.values.firstWhere((e) => e.name == v, orElse: () => UserRole.user);
}
extension BroadcastStatusX on BroadcastStatus {
  String get value => name;
  static BroadcastStatus from(String? v) =>
      BroadcastStatus.values.firstWhere((e) => e.name == v, orElse: () => BroadcastStatus.active);
}
extension ResponseStatusX on ResponseStatus {
  String get value => name;
  static ResponseStatus from(String? v) =>
      ResponseStatus.values.firstWhere((e) => e.name == v, orElse: () => ResponseStatus.accepted);
}
extension ReservationStatusX on ReservationStatus {
  String get label {
    switch (this) {
      case ReservationStatus.pending:          return 'Pending';
      case ReservationStatus.paymentInitiated: return 'Payment Initiated';
      case ReservationStatus.paid:             return 'Paid';
      case ReservationStatus.completed:        return 'Completed';
      case ReservationStatus.cancelled:        return 'Cancelled';
    }
  }
  static ReservationStatus from(String? v) {
    switch (v) {
      case 'payment_initiated': return ReservationStatus.paymentInitiated;
      default:
        return ReservationStatus.values.firstWhere(
          (e) => e.name == v, orElse: () => ReservationStatus.pending,
        );
    }
  }
  String get firestoreValue {
    if (this == ReservationStatus.paymentInitiated) return 'payment_initiated';
    return name;
  }
}

// ─── Helpers ──────────────────────────────────────────────────────────────────
DateTime? _ts(dynamic v) {
  if (v == null) return null;
  if (v is Timestamp) return v.toDate();
  if (v is DateTime) return v;
  return null;
}
List<String> _strList(dynamic v) =>
    v == null ? [] : List<String>.from(v as List);

// ═══════════════════════════════════════════════════════════════════════════════
// USER MODEL
// ═══════════════════════════════════════════════════════════════════════════════
class DeviceInfo {
  final String brand;
  final String model;
  final bool isPersonal;
  DeviceInfo({required this.brand, required this.model, this.isPersonal = true});

  Map<String, dynamic> toMap() => {'brand': brand, 'model': model, 'isPersonal': isPersonal};
  factory DeviceInfo.fromMap(Map<String, dynamic> m) => DeviceInfo(
    brand: m['brand'] as String? ?? '',
    model: m['model'] as String? ?? '',
    isPersonal: m['isPersonal'] as bool? ?? true,
  );
}

class AppUser {
  final String userId;
  final String name;
  final String phone;
  final String photoUrl;
  final UserRole role;
  final String fcmToken;
  final bool isPremium;
  final GeoPoint? location;
  final String address;
  final String city;
  final bool isActive;
  final DateTime? createdAt;
  // User-specific
  final String deviceBrand;
  final String deviceModel;
  final List<DeviceInfo> allDevices;
  final List<String> categoryPreferences;
  final double searchRadius;
  // Lifestyle (all optional)
  final bool? vehicleTwoWheeler;
  final bool? vehicleFourWheeler;
  final String? homeType;
  final int? householdMembers;
  final bool? hasPet;
  final String? petType;
  final List<String> appsUsed;
  final String? merchantId;

  AppUser({
    required this.userId,
    required this.name,
    required this.phone,
    this.photoUrl = '',
    this.role = UserRole.user,
    this.fcmToken = '',
    this.isPremium = false,
    this.location,
    this.address = '',
    this.city = '',
    this.isActive = true,
    this.createdAt,
    this.deviceBrand = '',
    this.deviceModel = '',
    this.allDevices = const [],
    this.categoryPreferences = const [],
    this.searchRadius = 3.0,
    this.vehicleTwoWheeler,
    this.vehicleFourWheeler,
    this.homeType,
    this.householdMembers,
    this.hasPet,
    this.petType,
    this.appsUsed = const [],
    this.merchantId,
  });

  bool get isOnboardingComplete => name.isNotEmpty && address.isNotEmpty;

  Map<String, dynamic> toMap() => {
    'name': name,
    'phone': phone,
    'photoUrl': photoUrl,
    'role': role.value,
    'fcmToken': fcmToken,
    'isPremium': isPremium,
    'location': location,
    'address': address,
    'city': city,
    'isActive': isActive,
    'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    'deviceBrand': deviceBrand,
    'deviceModel': deviceModel,
    'allDevices': allDevices.map((d) => d.toMap()).toList(),
    'categoryPreferences': categoryPreferences,
    'searchRadius': searchRadius,
    'vehicleTwoWheeler': vehicleTwoWheeler,
    'vehicleFourWheeler': vehicleFourWheeler,
    'homeType': homeType,
    'householdMembers': householdMembers,
    'hasPet': hasPet,
    'petType': petType,
    'appsUsed': appsUsed,
    'merchantId': merchantId,
  };

  factory AppUser.fromFirestore(DocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    return AppUser(
      userId: doc.id,
      name: m['name'] as String? ?? '',
      phone: m['phone'] as String? ?? '',
      photoUrl: m['photoUrl'] as String? ?? '',
      role: UserRoleX.from(m['role'] as String?),
      fcmToken: m['fcmToken'] as String? ?? '',
      isPremium: m['isPremium'] as bool? ?? false,
      location: m['location'] as GeoPoint?,
      address: m['address'] as String? ?? '',
      city: m['city'] as String? ?? '',
      isActive: m['isActive'] as bool? ?? true,
      createdAt: _ts(m['createdAt']),
      deviceBrand: m['deviceBrand'] as String? ?? '',
      deviceModel: m['deviceModel'] as String? ?? '',
      allDevices: (m['allDevices'] as List?)?.map((d) => DeviceInfo.fromMap(d as Map<String, dynamic>)).toList() ?? [],
      categoryPreferences: _strList(m['categoryPreferences']),
      searchRadius: (m['searchRadius'] as num?)?.toDouble() ?? 3.0,
      vehicleTwoWheeler: m['vehicleTwoWheeler'] as bool?,
      vehicleFourWheeler: m['vehicleFourWheeler'] as bool?,
      homeType: m['homeType'] as String?,
      householdMembers: m['householdMembers'] as int?,
      hasPet: m['hasPet'] as bool?,
      petType: m['petType'] as String?,
      appsUsed: _strList(m['appsUsed']),
      merchantId: m['merchantId'] as String?,
    );
  }

  AppUser copyWith({
    String? name, String? phone, String? photoUrl, UserRole? role,
    String? fcmToken, bool? isPremium, GeoPoint? location,
    String? address, String? city, bool? isActive,
    String? deviceBrand, String? deviceModel,
    List<DeviceInfo>? allDevices, List<String>? categoryPreferences,
    double? searchRadius, bool? vehicleTwoWheeler, bool? vehicleFourWheeler,
    String? homeType, int? householdMembers, bool? hasPet,
    String? petType, List<String>? appsUsed, String? merchantId,
  }) => AppUser(
    userId: userId,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    photoUrl: photoUrl ?? this.photoUrl,
    role: role ?? this.role,
    fcmToken: fcmToken ?? this.fcmToken,
    isPremium: isPremium ?? this.isPremium,
    location: location ?? this.location,
    address: address ?? this.address,
    city: city ?? this.city,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt,
    deviceBrand: deviceBrand ?? this.deviceBrand,
    deviceModel: deviceModel ?? this.deviceModel,
    allDevices: allDevices ?? this.allDevices,
    categoryPreferences: categoryPreferences ?? this.categoryPreferences,
    searchRadius: searchRadius ?? this.searchRadius,
    vehicleTwoWheeler: vehicleTwoWheeler ?? this.vehicleTwoWheeler,
    vehicleFourWheeler: vehicleFourWheeler ?? this.vehicleFourWheeler,
    homeType: homeType ?? this.homeType,
    householdMembers: householdMembers ?? this.householdMembers,
    hasPet: hasPet ?? this.hasPet,
    petType: petType ?? this.petType,
    appsUsed: appsUsed ?? this.appsUsed,
    merchantId: merchantId ?? this.merchantId,
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// MERCHANT MODEL
// ═══════════════════════════════════════════════════════════════════════════════
class Merchant {
  final String merchantId;
  final String userId;
  final String shopName;
  final String ownerName;
  final String phone;
  final String coverImageUrl;
  final String logoUrl;
  final String description;
  final List<String> categories;
  final List<String> productTags;
  final String openingTime;
  final String closingTime;
  final List<String> workingDays;
  final String shopLocationUrl;
  final GeoPoint? location;
  final String address;
  final String city;
  final String upiId;
  final String upiName;
  final bool isOpen;
  final bool isManualOverride;
  final bool isVerified;
  final double rating;
  final int totalReviews;
  final String fcmToken;
  final String geohash;
  final bool isPremium;
  final DateTime? createdAt;

  Merchant({
    required this.merchantId,
    required this.userId,
    required this.shopName,
    required this.ownerName,
    this.phone = '',
    this.coverImageUrl = '',
    this.logoUrl = '',
    this.description = '',
    this.categories = const [],
    this.productTags = const [],
    this.openingTime = '09:00',
    this.closingTime = '21:00',
    this.workingDays = const ['Mon','Tue','Wed','Thu','Fri','Sat'],
    this.shopLocationUrl = '',
    this.location,
    this.address = '',
    this.city = '',
    this.upiId = '',
    this.upiName = '',
    this.isOpen = false,
    this.isManualOverride = false,
    this.isVerified = false,
    this.rating = 0.0,
    this.totalReviews = 0,
    this.fcmToken = '',
    this.geohash = '',
    this.isPremium = false,
    this.createdAt,
  });

  double get distanceKm => 0; // computed at query time

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'shopName': shopName,
    'ownerName': ownerName,
    'phone': phone,
    'coverImageUrl': coverImageUrl,
    'logoUrl': logoUrl,
    'description': description,
    'categories': categories,
    'productTags': productTags,
    'openingTime': openingTime,
    'closingTime': closingTime,
    'workingDays': workingDays,
    'shopLocationUrl': shopLocationUrl,
    'location': location,
    'address': address,
    'city': city,
    'upiId': upiId,
    'upiName': upiName,
    'isOpen': isOpen,
    'isManualOverride': isManualOverride,
    'isVerified': isVerified,
    'rating': rating,
    'totalReviews': totalReviews,
    'fcmToken': fcmToken,
    'geohash': geohash,
    'isPremium': isPremium,
    'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
  };

  factory Merchant.fromFirestore(DocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    return Merchant(
      merchantId: doc.id,
      userId: m['userId'] as String? ?? '',
      shopName: m['shopName'] as String? ?? '',
      ownerName: m['ownerName'] as String? ?? '',
      phone: m['phone'] as String? ?? '',
      coverImageUrl: m['coverImageUrl'] as String? ?? '',
      logoUrl: m['logoUrl'] as String? ?? '',
      description: m['description'] as String? ?? '',
      categories: _strList(m['categories']),
      productTags: _strList(m['productTags']),
      openingTime: m['openingTime'] as String? ?? '09:00',
      closingTime: m['closingTime'] as String? ?? '21:00',
      workingDays: _strList(m['workingDays']),
      shopLocationUrl: m['shopLocationUrl'] as String? ?? '',
      location: m['location'] as GeoPoint?,
      address: m['address'] as String? ?? '',
      city: m['city'] as String? ?? '',
      upiId: m['upiId'] as String? ?? '',
      upiName: m['upiName'] as String? ?? '',
      isOpen: m['isOpen'] as bool? ?? false,
      isManualOverride: m['isManualOverride'] as bool? ?? false,
      isVerified: m['isVerified'] as bool? ?? false,
      rating: (m['rating'] as num?)?.toDouble() ?? 0.0,
      totalReviews: m['totalReviews'] as int? ?? 0,
      fcmToken: m['fcmToken'] as String? ?? '',
      geohash: m['geohash'] as String? ?? '',
      isPremium: m['isPremium'] as bool? ?? false,
      createdAt: _ts(m['createdAt']),
    );
  }

  Merchant copyWith({
    String? shopName, String? ownerName, String? phone,
    String? coverImageUrl, String? logoUrl, String? description,
    List<String>? categories, List<String>? productTags,
    String? openingTime, String? closingTime, List<String>? workingDays,
    String? shopLocationUrl, GeoPoint? location, String? address,
    String? city, String? upiId, String? upiName,
    bool? isOpen, bool? isManualOverride, bool? isVerified,
    double? rating, int? totalReviews, String? fcmToken,
    String? geohash, bool? isPremium,
  }) => Merchant(
    merchantId: merchantId,
    userId: userId,
    shopName: shopName ?? this.shopName,
    ownerName: ownerName ?? this.ownerName,
    phone: phone ?? this.phone,
    coverImageUrl: coverImageUrl ?? this.coverImageUrl,
    logoUrl: logoUrl ?? this.logoUrl,
    description: description ?? this.description,
    categories: categories ?? this.categories,
    productTags: productTags ?? this.productTags,
    openingTime: openingTime ?? this.openingTime,
    closingTime: closingTime ?? this.closingTime,
    workingDays: workingDays ?? this.workingDays,
    shopLocationUrl: shopLocationUrl ?? this.shopLocationUrl,
    location: location ?? this.location,
    address: address ?? this.address,
    city: city ?? this.city,
    upiId: upiId ?? this.upiId,
    upiName: upiName ?? this.upiName,
    isOpen: isOpen ?? this.isOpen,
    isManualOverride: isManualOverride ?? this.isManualOverride,
    isVerified: isVerified ?? this.isVerified,
    rating: rating ?? this.rating,
    totalReviews: totalReviews ?? this.totalReviews,
    fcmToken: fcmToken ?? this.fcmToken,
    geohash: geohash ?? this.geohash,
    isPremium: isPremium ?? this.isPremium,
    createdAt: createdAt,
  );
}

// ═══════════════════════════════════════════════════════════════════════════════
// BROADCAST MODEL
// ═══════════════════════════════════════════════════════════════════════════════
class Broadcast {
  final String broadcastId;
  final String userId;
  final String userQuery;
  final String detectedCategory;
  final List<String> detectedProducts;
  final GeoPoint? userLocation;
  final String userGeohash;
  final double radius;
  final BroadcastStatus status;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final List<String> notifiedMerchants;
  final List<String> acceptedMerchants;
  final List<String> rejectedMerchants;
  final List<String> scheduledMerchants;

  Broadcast({
    required this.broadcastId,
    required this.userId,
    required this.userQuery,
    this.detectedCategory = '',
    this.detectedProducts = const [],
    this.userLocation,
    this.userGeohash = '',
    this.radius = 3.0,
    this.status = BroadcastStatus.active,
    this.createdAt,
    this.expiresAt,
    this.notifiedMerchants = const [],
    this.acceptedMerchants = const [],
    this.rejectedMerchants = const [],
    this.scheduledMerchants = const [],
  });

  Duration get remainingTime {
    if (expiresAt == null) return Duration.zero;
    final remaining = expiresAt!.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool get isExpired => remainingTime == Duration.zero;

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'userQuery': userQuery,
    'detectedCategory': detectedCategory,
    'detectedProducts': detectedProducts,
    'userLocation': userLocation,
    'userGeohash': userGeohash,
    'radius': radius,
    'status': status.value,
    'createdAt': FieldValue.serverTimestamp(),
    'expiresAt': expiresAt != null
        ? Timestamp.fromDate(expiresAt!)
        : Timestamp.fromDate(DateTime.now().add(const Duration(seconds: 150))),
    'notifiedMerchants': notifiedMerchants,
    'acceptedMerchants': acceptedMerchants,
    'rejectedMerchants': rejectedMerchants,
    'scheduledMerchants': scheduledMerchants,
  };

  factory Broadcast.fromFirestore(DocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    return Broadcast(
      broadcastId: doc.id,
      userId: m['userId'] as String? ?? '',
      userQuery: m['userQuery'] as String? ?? '',
      detectedCategory: m['detectedCategory'] as String? ?? '',
      detectedProducts: _strList(m['detectedProducts']),
      userLocation: m['userLocation'] as GeoPoint?,
      userGeohash: m['userGeohash'] as String? ?? '',
      radius: (m['radius'] as num?)?.toDouble() ?? 3.0,
      status: BroadcastStatusX.from(m['status'] as String?),
      createdAt: _ts(m['createdAt']),
      expiresAt: _ts(m['expiresAt']),
      notifiedMerchants: _strList(m['notifiedMerchants']),
      acceptedMerchants: _strList(m['acceptedMerchants']),
      rejectedMerchants: _strList(m['rejectedMerchants']),
      scheduledMerchants: _strList(m['scheduledMerchants']),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// BROADCAST RESPONSE MODEL
// ═══════════════════════════════════════════════════════════════════════════════
class BroadcastResponse {
  final String responseId;
  final String broadcastId;
  final String merchantId;
  final String merchantName;
  final String merchantLocationUrl;
  final String userId;
  final ResponseStatus status;
  final DateTime? scheduledTime;
  final String merchantMessage;
  final double? proposedPrice;
  final DateTime? respondedAt;

  BroadcastResponse({
    required this.responseId,
    required this.broadcastId,
    required this.merchantId,
    required this.merchantName,
    this.merchantLocationUrl = '',
    required this.userId,
    this.status = ResponseStatus.accepted,
    this.scheduledTime,
    this.merchantMessage = '',
    this.proposedPrice,
    this.respondedAt,
  });

  Map<String, dynamic> toMap() => {
    'broadcastId': broadcastId,
    'merchantId': merchantId,
    'merchantName': merchantName,
    'merchantLocationUrl': merchantLocationUrl,
    'userId': userId,
    'status': status.value,
    'scheduledTime': scheduledTime != null ? Timestamp.fromDate(scheduledTime!) : null,
    'merchantMessage': merchantMessage,
    'proposedPrice': proposedPrice,
    'respondedAt': FieldValue.serverTimestamp(),
  };

  factory BroadcastResponse.fromFirestore(DocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    return BroadcastResponse(
      responseId: doc.id,
      broadcastId: m['broadcastId'] as String? ?? '',
      merchantId: m['merchantId'] as String? ?? '',
      merchantName: m['merchantName'] as String? ?? '',
      merchantLocationUrl: m['merchantLocationUrl'] as String? ?? '',
      userId: m['userId'] as String? ?? '',
      status: ResponseStatusX.from(m['status'] as String?),
      scheduledTime: _ts(m['scheduledTime']),
      merchantMessage: m['merchantMessage'] as String? ?? '',
      proposedPrice: (m['proposedPrice'] as num?)?.toDouble(),
      respondedAt: _ts(m['respondedAt']),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// RESERVATION MODEL
// ═══════════════════════════════════════════════════════════════════════════════
class Reservation {
  final String reservationId;
  final String userId;
  final String merchantId;
  final String broadcastId;
  final String shopName;
  final String productDescription;
  final double amount;
  final String upiId;
  final String upiName;
  final ReservationStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Reservation({
    required this.reservationId,
    required this.userId,
    required this.merchantId,
    required this.broadcastId,
    required this.shopName,
    required this.productDescription,
    required this.amount,
    required this.upiId,
    required this.upiName,
    this.status = ReservationStatus.pending,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'merchantId': merchantId,
    'broadcastId': broadcastId,
    'shopName': shopName,
    'productDescription': productDescription,
    'amount': amount,
    'upiId': upiId,
    'upiName': upiName,
    'status': status.firestoreValue,
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  };

  factory Reservation.fromFirestore(DocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    return Reservation(
      reservationId: doc.id,
      userId: m['userId'] as String? ?? '',
      merchantId: m['merchantId'] as String? ?? '',
      broadcastId: m['broadcastId'] as String? ?? '',
      shopName: m['shopName'] as String? ?? '',
      productDescription: m['productDescription'] as String? ?? '',
      amount: (m['amount'] as num?)?.toDouble() ?? 0.0,
      upiId: m['upiId'] as String? ?? '',
      upiName: m['upiName'] as String? ?? '',
      status: ReservationStatusX.from(m['status'] as String?),
      createdAt: _ts(m['createdAt']),
      updatedAt: _ts(m['updatedAt']),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// MERCHANT OFFER MODEL
// ═══════════════════════════════════════════════════════════════════════════════
class MerchantOffer {
  final String offerId;
  final String merchantId;
  final String merchantName;
  final GeoPoint? merchantLocation;
  final String merchantGeohash;
  final String title;
  final String description;
  final List<String> targetCategories;
  final List<String> targetProducts;
  final List<String> targetDeviceBrands;
  final String discountText;
  final DateTime? validTill;
  final double broadcastRadius;
  final DateTime? broadcastedAt;
  final List<String> targetedUserIds;

  MerchantOffer({
    required this.offerId,
    required this.merchantId,
    required this.merchantName,
    this.merchantLocation,
    this.merchantGeohash = '',
    required this.title,
    required this.description,
    this.targetCategories = const [],
    this.targetProducts = const [],
    this.targetDeviceBrands = const [],
    this.discountText = '',
    this.validTill,
    this.broadcastRadius = 5.0,
    this.broadcastedAt,
    this.targetedUserIds = const [],
  });

  bool get isActive => validTill != null && validTill!.isAfter(DateTime.now());

  Map<String, dynamic> toMap() => {
    'merchantId': merchantId,
    'merchantName': merchantName,
    'merchantLocation': merchantLocation,
    'merchantGeohash': merchantGeohash,
    'title': title,
    'description': description,
    'targetCategories': targetCategories,
    'targetProducts': targetProducts,
    'targetDeviceBrands': targetDeviceBrands,
    'discountText': discountText,
    'validTill': validTill != null ? Timestamp.fromDate(validTill!) : null,
    'broadcastRadius': broadcastRadius,
    'broadcastedAt': FieldValue.serverTimestamp(),
    'targetedUserIds': targetedUserIds,
  };

  factory MerchantOffer.fromFirestore(DocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    return MerchantOffer(
      offerId: doc.id,
      merchantId: m['merchantId'] as String? ?? '',
      merchantName: m['merchantName'] as String? ?? '',
      merchantLocation: m['merchantLocation'] as GeoPoint?,
      merchantGeohash: m['merchantGeohash'] as String? ?? '',
      title: m['title'] as String? ?? '',
      description: m['description'] as String? ?? '',
      targetCategories: _strList(m['targetCategories']),
      targetProducts: _strList(m['targetProducts']),
      targetDeviceBrands: _strList(m['targetDeviceBrands']),
      discountText: m['discountText'] as String? ?? '',
      validTill: _ts(m['validTill']),
      broadcastRadius: (m['broadcastRadius'] as num?)?.toDouble() ?? 5.0,
      broadcastedAt: _ts(m['broadcastedAt']),
      targetedUserIds: _strList(m['targetedUserIds']),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// NOTIFICATION MODEL
// ═══════════════════════════════════════════════════════════════════════════════
class AppNotification {
  final String notificationId;
  final String userId;
  final String type;
  final String title;
  final String body;
  final String imageUrl;
  final Map<String, dynamic> data;
  final bool isRead;
  final DateTime? createdAt;

  AppNotification({
    required this.notificationId,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    this.imageUrl = '',
    this.data = const {},
    this.isRead = false,
    this.createdAt,
  });

  factory AppNotification.fromFirestore(DocumentSnapshot doc) {
    final m = doc.data() as Map<String, dynamic>;
    return AppNotification(
      notificationId: doc.id,
      userId: m['userId'] as String? ?? '',
      type: m['type'] as String? ?? '',
      title: m['title'] as String? ?? '',
      body: m['body'] as String? ?? '',
      imageUrl: m['imageUrl'] as String? ?? '',
      data: m['data'] as Map<String, dynamic>? ?? {},
      isRead: m['isRead'] as bool? ?? false,
      createdAt: _ts(m['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'type': type,
    'title': title,
    'body': body,
    'imageUrl': imageUrl,
    'data': data,
    'isRead': isRead,
    'createdAt': FieldValue.serverTimestamp(),
  };
}
