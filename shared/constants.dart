/// NearbyPick Shared Constants
/// This file contains constants used across User, Merchant, and Admin apps

library nearbypick_shared;

/// Brand Colors
class AppColors {
  // Primary colors
  static const primaryBlue = 0xFF005FCC; // Cobalt Blue
  static const primaryDark = 0xFF003D8A;
  static const accent = 0xFF00B4D8; // Sky Cyan
  
  // Status colors
  static const success = 0xFF22C55E; // Open/Success
  static const warning = 0xFFF59E0B; // Scheduled/Pending
  static const error = 0xFFEF4444; // Reject/Error
  
  // Background colors
  static const backgroundLight = 0xFFF5F8FF;
  static const backgroundDark = 0xFF0A0F1C;
  static const surfaceLight = 0xFFFFFFFF;
  static const surfaceDark = 0xFF141824;
  
  // Text colors
  static const textPrimary = 0xFF0F172A;
  static const textSecondary = 0xFF64748B;
  static const textMuted = 0xFF94A3B8;
}

/// Product Categories (20 Indian categories)
class ProductCategory {
  final String id;
  final String name;
  final String icon; // Material Icon name
  final int color; // Color hex value

  const ProductCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'color': '#${color.toRadixString(16).substring(2).toUpperCase()}',
    };
  }

  factory ProductCategory.fromMap(Map<String, dynamic> map) {
    String colorStr = map['color'] as String;
    if (colorStr.startsWith('#')) colorStr = colorStr.substring(1);
    if (colorStr.length == 6) colorStr = 'FF$colorStr';
    
    return ProductCategory(
      id: map['id'] as String,
      name: map['name'] as String,
      icon: map['icon'] as String,
      color: int.parse(colorStr, radix: 16),
    );
  }
}

/// All 20 Categories
class AppCategories {
  static const List<ProductCategory> all = [
    ProductCategory(
      id: 'groceries',
      name: 'Groceries',
      icon: 'shopping_basket',
      color: 0xFF22C55E,
    ),
    ProductCategory(
      id: 'vegetables_fruits',
      name: 'Vegetables & Fruits',
      icon: 'eco',
      color: 0xFF16A34A,
    ),
    ProductCategory(
      id: 'dairy_eggs',
      name: 'Dairy & Eggs',
      icon: 'egg_alt',
      color: 0xFFFBBF24,
    ),
    ProductCategory(
      id: 'meat_seafood',
      name: 'Meat & Seafood',
      icon: 'set_meal',
      color: 0xFFEF4444,
    ),
    ProductCategory(
      id: 'mobile_electronics',
      name: 'Mobile & Electronics',
      icon: 'smartphone',
      color: 0xFF3B82F6,
    ),
    ProductCategory(
      id: 'hardware_tools',
      name: 'Hardware & Tools',
      icon: 'hardware',
      color: 0xFF78716C,
    ),
    ProductCategory(
      id: 'pharmacy_health',
      name: 'Pharmacy & Health',
      icon: 'local_pharmacy',
      color: 0xFFEC4899,
    ),
    ProductCategory(
      id: 'clothing_fashion',
      name: 'Clothing & Fashion',
      icon: 'checkroom',
      color: 0xFFA855F7,
    ),
    ProductCategory(
      id: 'stationery_books',
      name: 'Stationery & Books',
      icon: 'menu_book',
      color: 0xFFF97316,
    ),
    ProductCategory(
      id: 'home_kitchen',
      name: 'Home & Kitchen',
      icon: 'kitchen',
      color: 0xFF06B6D4,
    ),
    ProductCategory(
      id: 'furniture',
      name: 'Furniture',
      icon: 'chair',
      color: 0xFFD97706,
    ),
    ProductCategory(
      id: 'automobile_parts',
      name: 'Automobile Parts',
      icon: 'car_repair',
      color: 0xFF64748B,
    ),
    ProductCategory(
      id: 'bakery_sweets',
      name: 'Bakery & Sweets',
      icon: 'cake',
      color: 0xFFF472B6,
    ),
    ProductCategory(
      id: 'restaurants_food',
      name: 'Restaurants & Food',
      icon: 'restaurant',
      color: 0xFFEF4444,
    ),
    ProductCategory(
      id: 'salon_beauty',
      name: 'Salon & Beauty',
      icon: 'content_cut',
      color: 0xFF8B5CF6,
    ),
    ProductCategory(
      id: 'sports_fitness',
      name: 'Sports & Fitness',
      icon: 'fitness_center',
      color: 0xFF10B981,
    ),
    ProductCategory(
      id: 'baby_kids',
      name: 'Baby & Kids',
      icon: 'child_care',
      color: 0xFFFB923C,
    ),
    ProductCategory(
      id: 'jewellery',
      name: 'Jewellery',
      icon: 'diamond',
      color: 0xFFF59E0B,
    ),
    ProductCategory(
      id: 'pet_supplies',
      name: 'Pet Supplies',
      icon: 'pets',
      color: 0xFF84CC16,
    ),
    ProductCategory(
      id: 'agricultural_supplies',
      name: 'Agricultural Supplies',
      icon: 'agriculture',
      color: 0xFF15803D,
    ),
  ];

  static ProductCategory? getById(String id) {
    try {
      return all.firstWhere((cat) => cat.id == id);
    } catch (e) {
      return null;
    }
  }

  static List<ProductCategory> getByIds(List<String> ids) {
    return ids.map((id) => getById(id)).where((cat) => cat != null).cast<ProductCategory>().toList();
  }
}

/// Device Brands for onboarding
class DeviceBrands {
  static const List<String> all = [
    'Apple',
    'Samsung',
    'Google',
    'OnePlus',
    'Xiaomi',
    'Vivo',
    'Oppo',
    'Realme',
    'Motorola',
    'Nokia',
    'Other',
  ];
}

/// Popular apps for user preferences
class PopularApps {
  static const List<String> all = [
    'Swiggy',
    'Zomato',
    'Amazon',
    'Flipkart',
    'Meesho',
    'BigBasket',
    'Dunzo',
    'Blinkit',
    'Zepto',
    'PhonePe',
    'Paytm',
    'Google Pay',
    'Other',
  ];
}

/// App configuration defaults
class AppConfig {
  static const int defaultSearchRadius = 3; // km
  static const int premiumSearchRadius = 15; // km
  static const int broadcastTimeoutSeconds = 150; // 2.5 minutes
  static const int normalRadiusMin = 2;
  static const int normalRadiusMax = 5;
  static const int premiumRadiusMax = 15;
  
  static const String countryCode = '+91'; // India
  static const int phoneDigits = 10;
  static const int otpDigits = 6;
  static const int otpResendSeconds = 60;
}

/// Broadcast status
enum BroadcastStatus {
  active,
  completed,
  expired,
  error;

  String get displayName {
    switch (this) {
      case BroadcastStatus.active:
        return 'Active';
      case BroadcastStatus.completed:
        return 'Completed';
      case BroadcastStatus.expired:
        return 'Expired';
      case BroadcastStatus.error:
        return 'Error';
    }
  }
}

/// Merchant response status
enum ResponseStatus {
  accepted,
  rejected,
  scheduled;

  String get displayName {
    switch (this) {
      case ResponseStatus.accepted:
        return 'Accepted';
      case ResponseStatus.rejected:
        return 'Rejected';
      case ResponseStatus.scheduled:
        return 'Scheduled';
    }
  }

  int get color {
    switch (this) {
      case ResponseStatus.accepted:
        return AppColors.success;
      case ResponseStatus.rejected:
        return AppColors.error;
      case ResponseStatus.scheduled:
        return AppColors.warning;
    }
  }
}

/// Reservation status
enum ReservationStatus {
  pending,
  paymentInitiated,
  paid,
  completed,
  cancelled;

  String get displayName {
    switch (this) {
      case ReservationStatus.pending:
        return 'Pending';
      case ReservationStatus.paymentInitiated:
        return 'Payment Initiated';
      case ReservationStatus.paid:
        return 'Paid';
      case ReservationStatus.completed:
        return 'Completed';
      case ReservationStatus.cancelled:
        return 'Cancelled';
    }
  }

  int get color {
    switch (this) {
      case ReservationStatus.pending:
        return AppColors.warning;
      case ReservationStatus.paymentInitiated:
        return AppColors.accent;
      case ReservationStatus.paid:
        return AppColors.success;
      case ReservationStatus.completed:
        return AppColors.primaryBlue;
      case ReservationStatus.cancelled:
        return AppColors.error;
    }
  }
}

/// User role
enum UserRole {
  user,
  merchant;

  String get displayName {
    switch (this) {
      case UserRole.user:
        return 'Customer';
      case UserRole.merchant:
        return 'Merchant';
    }
  }
}

/// Notification type
enum NotificationType {
  newRequest,
  broadcastAccepted,
  broadcastExpired,
  offerReceived,
  reservationUpdate,
  reservationIncoming;

  String get displayName {
    switch (this) {
      case NotificationType.newRequest:
        return 'New Request';
      case NotificationType.broadcastAccepted:
        return 'Broadcast Accepted';
      case NotificationType.broadcastExpired:
        return 'Broadcast Expired';
      case NotificationType.offerReceived:
        return 'Offer Received';
      case NotificationType.reservationUpdate:
        return 'Reservation Update';
      case NotificationType.reservationIncoming:
        return 'Incoming Reservation';
    }
  }

  static NotificationType? fromString(String type) {
    switch (type) {
      case 'new_request':
        return NotificationType.newRequest;
      case 'broadcast_accepted':
        return NotificationType.broadcastAccepted;
      case 'broadcast_expired':
        return NotificationType.broadcastExpired;
      case 'offer_received':
        return NotificationType.offerReceived;
      case 'reservation_update':
        return NotificationType.reservationUpdate;
      case 'reservation_incoming':
        return NotificationType.reservationIncoming;
      default:
        return null;
    }
  }
}
