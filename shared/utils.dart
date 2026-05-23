/// NearbyPick Utility Functions
/// Shared utilities for geohash, distance calculation, and validation

import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';

/// Geohash utilities for location-based queries
class GeohashUtils {
  static const String BASE32 = '0123456789bcdefghjkmnpqrstuvwxyz';
  
  /// Encode latitude and longitude to geohash
  static String encode(double latitude, double longitude, {int precision = 9}) {
    double latMin = -90.0, latMax = 90.0;
    double lonMin = -180.0, lonMax = 180.0;
    
    String geohash = '';
    int bits = 0;
    int bitsTotal = 0;
    bool isEven = true;
    
    while (geohash.length < precision) {
      double mid;
      
      if (isEven) {
        // Longitude
        mid = (lonMin + lonMax) / 2;
        if (longitude >= mid) {
          bits |= (1 << (4 - bitsTotal));
          lonMin = mid;
        } else {
          lonMax = mid;
        }
      } else {
        // Latitude
        mid = (latMin + latMax) / 2;
        if (latitude >= mid) {
          bits |= (1 << (4 - bitsTotal));
          latMin = mid;
        } else {
          latMax = mid;
        }
      }
      
      isEven = !isEven;
      bitsTotal++;
      
      if (bitsTotal == 5) {
        geohash += BASE32[bits];
        bits = 0;
        bitsTotal = 0;
      }
    }
    
    return geohash;
  }
  
  /// Calculate distance between two points using Haversine formula (in km)
  static double distanceBetween(
    double lat1, double lon1,
    double lat2, double lon2,
  ) {
    const double earthRadius = 6371.0; // km
    
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) * math.cos(_toRadians(lat2)) *
        math.sin(dLon / 2) * math.sin(dLon / 2);
    
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    
    return earthRadius * c;
  }
  
  static double _toRadians(double degrees) {
    return degrees * math.pi / 180;
  }
  
  /// Get geohash query bounds for radius search
  static List<String> queryBounds(double latitude, double longitude, double radiusKm) {
    // Calculate appropriate precision based on radius
    int precision = _precisionForRadius(radiusKm);
    
    // Get center geohash
    String centerHash = encode(latitude, longitude, precision: precision);
    
    // Get neighbor geohashes to cover the radius
    List<String> bounds = [centerHash];
    
    // Add neighbors if radius requires it
    if (radiusKm > 1) {
      bounds.addAll(_getNeighbors(centerHash));
    }
    
    return bounds;
  }
  
  static int _precisionForRadius(double radiusKm) {
    if (radiusKm <= 0.019) return 9; // ~19m
    if (radiusKm <= 0.076) return 8; // ~76m
    if (radiusKm <= 0.61) return 7;  // ~610m
    if (radiusKm <= 2.4) return 6;   // ~2.4km
    if (radiusKm <= 20) return 5;    // ~20km
    if (radiusKm <= 78) return 4;    // ~78km
    return 3;                        // ~630km
  }
  
  static List<String> _getNeighbors(String geohash) {
    // Simplified neighbor calculation - returns geohash prefixes for querying
    if (geohash.isEmpty) return [];
    
    String prefix = geohash.substring(0, geohash.length - 1);
    List<String> neighbors = [];
    
    // Add variations of last character
    for (int i = 0; i < BASE32.length; i++) {
      neighbors.add(prefix + BASE32[i]);
    }
    
    return neighbors;
  }
}

/// UPI payment utilities
class UpiUtils {
  /// Build UPI deep link for payment
  static String buildUpiDeepLink({
    required String upiId,
    required String payeeName,
    required double amount,
    required String transactionNote,
  }) {
    return 'upi://pay'
        '?pa=${Uri.encodeComponent(upiId)}'
        '&pn=${Uri.encodeComponent(payeeName)}'
        '&am=${amount.toStringAsFixed(2)}'
        '&cu=INR'
        '&tn=${Uri.encodeComponent(transactionNote)}';
  }
  
  /// Validate UPI ID format
  static bool isValidUpiId(String upiId) {
    final regex = RegExp(r'^[\w.-]+@[\w]+$');
    return regex.hasMatch(upiId);
  }
  
  /// Mask UPI ID for display
  static String maskUpiId(String upiId) {
    if (!upiId.contains('@')) return upiId;
    
    final parts = upiId.split('@');
    final username = parts[0];
    final bank = parts[1];
    
    if (username.length <= 4) {
      return '****@$bank';
    }
    
    final masked = username.substring(0, 2) + '****' + username.substring(username.length - 2);
    return '$masked@$bank';
  }
}

/// Phone number validation utilities
class PhoneUtils {
  /// Validate Indian phone number (10 digits)
  static bool isValidIndianPhone(String phone) {
    // Remove any non-digit characters
    final cleaned = phone.replaceAll(RegExp(r'\D'), '');
    
    // Should be exactly 10 digits
    if (cleaned.length != 10) return false;
    
    // Should start with 6, 7, 8, or 9
    final firstDigit = int.parse(cleaned[0]);
    return firstDigit >= 6 && firstDigit <= 9;
  }
  
  /// Format phone number for display
  static String formatIndianPhone(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'\D'), '');
    if (cleaned.length != 10) return phone;
    
    // Format as XXXXX XXXXX
    return '${cleaned.substring(0, 5)} ${cleaned.substring(5)}';
  }
  
  /// Get full phone with country code
  static String withCountryCode(String phone, {String countryCode = '+91'}) {
    final cleaned = phone.replaceAll(RegExp(r'\D'), '');
    return '$countryCode$cleaned';
  }
}

/// Time and date utilities
class TimeUtils {
  /// Check if current time is between opening and closing hours
  static bool isWithinHours(String openingTime, String closingTime) {
    try {
      final now = DateTime.now();
      final currentMinutes = now.hour * 60 + now.minute;
      
      final openParts = openingTime.split(':');
      final openMinutes = int.parse(openParts[0]) * 60 + int.parse(openParts[1]);
      
      final closeParts = closingTime.split(':');
      final closeMinutes = int.parse(closeParts[0]) * 60 + int.parse(closeParts[1]);
      
      return currentMinutes >= openMinutes && currentMinutes <= closeMinutes;
    } catch (e) {
      return false;
    }
  }
  
  /// Check if current day is in working days
  static bool isWorkingDay(List<String> workingDays) {
    final now = DateTime.now();
    final dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final currentDay = dayNames[now.weekday % 7];
    
    return workingDays.contains(currentDay);
  }
  
  /// Format time for display (HH:MM AM/PM)
  static String formatTime(String time24) {
    try {
      final parts = time24.split(':');
      int hour = int.parse(parts[0]);
      final minute = parts[1];
      
      final period = hour >= 12 ? 'PM' : 'AM';
      if (hour > 12) hour -= 12;
      if (hour == 0) hour = 12;
      
      return '$hour:$minute $period';
    } catch (e) {
      return time24;
    }
  }
  
  /// Get time ago string (e.g., "2 hours ago")
  static String timeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inDays > 7) {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }
  
  /// Format countdown timer (MM:SS)
  static String formatCountdown(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

/// String validation utilities
class ValidationUtils {
  /// Validate email format
  static bool isValidEmail(String email) {
    final regex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return regex.hasMatch(email);
  }
  
  /// Validate URL format
  static bool isValidUrl(String url) {
    try {
      final uri = Uri.parse(url);
      return uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https');
    } catch (e) {
      return false;
    }
  }
  
  /// Validate Google Maps URL
  static bool isValidGoogleMapsUrl(String url) {
    return url.contains('maps.google.com') || url.contains('goo.gl/maps');
  }
  
  /// Clean and validate shop name
  static String? validateShopName(String? name) {
    if (name == null || name.trim().isEmpty) {
      return 'Shop name is required';
    }
    if (name.trim().length < 3) {
      return 'Shop name must be at least 3 characters';
    }
    if (name.trim().length > 50) {
      return 'Shop name must be less than 50 characters';
    }
    return null;
  }
  
  /// Validate price/amount
  static String? validateAmount(String? amount) {
    if (amount == null || amount.trim().isEmpty) {
      return 'Amount is required';
    }
    
    final value = double.tryParse(amount);
    if (value == null) {
      return 'Enter a valid amount';
    }
    if (value <= 0) {
      return 'Amount must be greater than 0';
    }
    if (value > 100000) {
      return 'Amount too large';
    }
    
    return null;
  }
}

/// Firebase utilities
class FirebaseUtils {
  /// Convert Firestore Timestamp to DateTime safely
  static DateTime? timestampToDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    
    if (timestamp is Timestamp) {
      return timestamp.toDate();
    }
    
    if (timestamp is DateTime) {
      return timestamp;
    }
    
    return null;
  }
  
  /// Convert GeoPoint to readable address (placeholder for geocoding)
  static String geoPointToAddress(GeoPoint geoPoint) {
    // This would normally use geocoding service
    return '${geoPoint.latitude.toStringAsFixed(4)}, ${geoPoint.longitude.toStringAsFixed(4)}';
  }
  
  /// Safe array cast
  static List<String> safeStringList(dynamic value) {
    if (value == null) return [];
    if (value is List) {
      return value.map((e) => e.toString()).toList();
    }
    return [];
  }
  
  /// Safe map cast
  static Map<String, dynamic> safeMap(dynamic value) {
    if (value == null) return {};
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }
}

/// Number formatting utilities
class NumberUtils {
  /// Format distance with unit
  static String formatDistance(double km) {
    if (km < 1) {
      return '${(km * 1000).toStringAsFixed(0)} m';
    }
    return '${km.toStringAsFixed(1)} km';
  }
  
  /// Format price in INR
  static String formatPrice(double amount) {
    if (amount >= 100000) {
      return '₹${(amount / 100000).toStringAsFixed(2)} L';
    }
    if (amount >= 1000) {
      return '₹${(amount / 1000).toStringAsFixed(2)} K';
    }
    return '₹${amount.toStringAsFixed(0)}';
  }
  
  /// Format rating
  static String formatRating(double rating) {
    return rating.toStringAsFixed(1);
  }
}

/// Debug utilities
class DebugUtils {
  /// Log only in debug mode
  static void log(String message) {
    if (kDebugMode) {
      debugPrint('🔍 NearbyPick: $message');
    }
  }
  
  /// Log error
  static void logError(String message, [dynamic error]) {
    if (kDebugMode) {
      debugPrint('❌ NearbyPick Error: $message');
      if (error != null) {
        debugPrint('   Details: $error');
      }
    }
  }
}

// Import for debugPrint
import 'package:flutter/foundation.dart';
