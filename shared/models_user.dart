/// NearbyPick Data Models
/// Shared models for User, Merchant, Broadcast, and other entities

import 'package:cloud_firestore/cloud_firestore.dart';

/// Device information
class DeviceInfo {
  final String brand;
  final String model;
  final bool isPersonal;

  DeviceInfo({
    required this.brand,
    required this.model,
    this.isPersonal = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'brand': brand,
      'model': model,
      'isPersonal': isPersonal,
    };
  }

  factory DeviceInfo.fromMap(Map<String, dynamic> map) {
    return DeviceInfo(
      brand: map['brand'] as String? ?? '',
      model: map['model'] as String? ?? '',
      isPersonal: map['isPersonal'] as bool? ?? true,
    );
  }
}

/// Product preference
class ProductPreference {
  final String category;
  final List<String> products;

  ProductPreference({
    required this.category,
    required this.products,
  });

  Map<String, dynamic> toMap() {
    return {
      'category': category,
      'products': products,
    };
  }

  factory ProductPreference.fromMap(Map<String, dynamic> map) {
    return ProductPreference(
      category: map['category'] as String? ?? '',
      products: List<String>.from(map['products'] as List? ?? []),
    );
  }
}

/// User model
class AppUser {
  final String userId;
  final String name;
  final String phone;
  final String photoUrl;
  final String role; // "user" or "merchant"
  final String fcmToken;
  final bool isPremium;
  final GeoPoint location;
  final String address;
  final String city;
  final bool isActive;
  final DateTime? createdAt;

  // User-specific fields
  final String? deviceBrand;
  final String? deviceModel;
  final List<DeviceInfo> allDevices;
  final List<String> categoryPreferences;
  final double searchRadius;

  // Optional lifestyle fields
  final bool? vehicleTwoWheeler;
  final bool? vehicleFourWheeler;
  final String? homeType; // "own", "rental", null
  final int? householdMembers;
  final bool? hasPet;
  final String? petType;
  final List<String> appsUsed;
  final List<ProductPreference> productPreferences;
  final String? merchantId;

  AppUser({
    required this.userId,
    required this.name,
    required this.phone,
    this.photoUrl = '',
    this.role = 'user',
    this.fcmToken = '',
    this.isPremium = false,
    required this.location,
    required this.address,
    required this.city,
    this.isActive = true,
    this.createdAt,
    this.deviceBrand,
    this.deviceModel,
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
    this.productPreferences = const [],
    this.merchantId,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'phone': phone,
      'photoUrl': photoUrl,
      'role': role,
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
      'productPreferences': productPreferences.map((p) => p.toMap()).toList(),
      'merchantId': merchantId,
    };
  }

  factory AppUser.fromFirestore(Map<String, dynamic> data, String userId) {
    return AppUser(
      userId: userId,
      name: data['name'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      photoUrl: data['photoUrl'] as String? ?? '',
      role: data['role'] as String? ?? 'user',
      fcmToken: data['fcmToken'] as String? ?? '',
      isPremium: data['isPremium'] as bool? ?? false,
      location: data['location'] as GeoPoint? ?? const GeoPoint(0, 0),
      address: data['address'] as String? ?? '',
      city: data['city'] as String? ?? '',
      isActive: data['isActive'] as bool? ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      deviceBrand: data['deviceBrand'] as String?,
      deviceModel: data['deviceModel'] as String?,
      allDevices: (data['allDevices'] as List?)
              ?.map((d) => DeviceInfo.fromMap(d as Map<String, dynamic>))
              .toList() ??
          [],
      categoryPreferences: List<String>.from(data['categoryPreferences'] as List? ?? []),
      searchRadius: (data['searchRadius'] as num?)?.toDouble() ?? 3.0,
      vehicleTwoWheeler: data['vehicleTwoWheeler'] as bool?,
      vehicleFourWheeler: data['vehicleFourWheeler'] as bool?,
      homeType: data['homeType'] as String?,
      householdMembers: data['householdMembers'] as int?,
      hasPet: data['hasPet'] as bool?,
      petType: data['petType'] as String?,
      appsUsed: List<String>.from(data['appsUsed'] as List? ?? []),
      productPreferences: (data['productPreferences'] as List?)
              ?.map((p) => ProductPreference.fromMap(p as Map<String, dynamic>))
              .toList() ??
          [],
      merchantId: data['merchantId'] as String?,
    );
  }

  AppUser copyWith({
    String? name,
    String? phone,
    String? photoUrl,
    String? role,
    String? fcmToken,
    bool? isPremium,
    GeoPoint? location,
    String? address,
    String? city,
    bool? isActive,
    DateTime? createdAt,
    String? deviceBrand,
    String? deviceModel,
    List<DeviceInfo>? allDevices,
    List<String>? categoryPreferences,
    double? searchRadius,
    bool? vehicleTwoWheeler,
    bool? vehicleFourWheeler,
    String? homeType,
    int? householdMembers,
    bool? hasPet,
    String? petType,
    List<String>? appsUsed,
    List<ProductPreference>? productPreferences,
    String? merchantId,
  }) {
    return AppUser(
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
      createdAt: createdAt ?? this.createdAt,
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
      productPreferences: productPreferences ?? this.productPreferences,
      merchantId: merchantId ?? this.merchantId,
    );
  }
}
