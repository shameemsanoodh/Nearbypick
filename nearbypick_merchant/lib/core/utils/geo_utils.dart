import 'dart:math' as math;

// ─── Geo Utils ────────────────────────────────────────────────────────────────
class GeoUtils {
  GeoUtils._();

  static const _chars = '0123456789bcdefghjkmnpqrstuvwxyz';

  /// Encode lat/lng to geohash string
  static String encode(double lat, double lng, {int precision = 9}) {
    double minLat = -90, maxLat = 90;
    double minLon = -180, maxLon = 180;
    final buf = StringBuffer();
    int bits = 0, bitsTotal = 0, hashValue = 0;

    while (buf.length < precision) {
      double mid;
      if (bitsTotal.isEven) {
        mid = (minLon + maxLon) / 2;
        if (lng > mid) { hashValue = (hashValue << 1) + 1; minLon = mid; }
        else           { hashValue = hashValue << 1;        maxLon = mid; }
      } else {
        mid = (minLat + maxLat) / 2;
        if (lat > mid) { hashValue = (hashValue << 1) + 1; minLat = mid; }
        else           { hashValue = hashValue << 1;        maxLat = mid; }
      }
      bits++;
      bitsTotal++;
      if (bits == 5) {
        buf.write(_chars[hashValue]);
        bits = 0;
        hashValue = 0;
      }
    }
    return buf.toString();
  }

  /// Get 9 neighbor prefixes (center + 8 around) at a shorter precision
  static List<String> neighborPrefixes(String hash) {
    // Return center hash plus adjacent prefix variations
    final Set<String> prefixes = {hash};
    // Simple set — for production use full neighbor calculation
    for (int i = 0; i < _chars.length; i++) {
      final candidate = hash.substring(0, hash.length - 1) + _chars[i];
      prefixes.add(candidate);
    }
    return prefixes.toList();
  }

  /// Haversine distance in km
  static double distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371.0;
    final dLat = _rad(lat2 - lat1);
    final dLon = _rad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(lat1)) * math.cos(_rad(lat2)) *
        math.sin(dLon / 2) * math.sin(dLon / 2);
    return R * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  static double _rad(double deg) => deg * math.pi / 180;

  static String formatDistance(double km) {
    if (km < 1) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(1)} km';
  }
}

// ─── UPI Utils ────────────────────────────────────────────────────────────────
class UpiUtils {
  UpiUtils._();

  static String buildDeepLink({
    required String upiId,
    required String payeeName,
    required double amount,
    String transactionNote = 'NearbyPick Reservation',
  }) =>
      'upi://pay'
      '?pa=${Uri.encodeComponent(upiId)}'
      '&pn=${Uri.encodeComponent(payeeName)}'
      '&am=${amount.toStringAsFixed(2)}'
      '&cu=INR'
      '&tn=${Uri.encodeComponent(transactionNote)}';

  static bool isValid(String upiId) =>
      RegExp(r'^[\w.\-]+@[\w]+$').hasMatch(upiId);

  static String mask(String upiId) {
    if (!upiId.contains('@')) return upiId;
    final parts = upiId.split('@');
    final u = parts[0];
    final masked = u.length > 4
        ? '${u.substring(0, 2)}****${u.substring(u.length - 2)}'
        : '****';
    return '$masked@${parts[1]}';
  }
}

// ─── Time Utils ───────────────────────────────────────────────────────────────
class TimeUtils {
  TimeUtils._();

  static bool isOpenNow(String openingTime, String closingTime, List<String> workingDays) {
    final now = DateTime.now();
    final dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    if (!workingDays.contains(dayNames[now.weekday % 7])) return false;
    final cur = now.hour * 60 + now.minute;
    final open = _minutes(openingTime);
    final close = _minutes(closingTime);
    return cur >= open && cur <= close;
  }

  static int _minutes(String t) {
    final parts = t.split(':');
    if (parts.length < 2) return 0;
    return int.tryParse(parts[0])! * 60 + (int.tryParse(parts[1]) ?? 0);
  }

  static String to12h(String time24) {
    final parts = time24.split(':');
    if (parts.length < 2) return time24;
    int h = int.tryParse(parts[0]) ?? 0;
    final m = parts[1];
    final p = h >= 12 ? 'PM' : 'AM';
    if (h == 0) h = 12;
    else if (h > 12) h -= 12;
    return '$h:$m $p';
  }

  static String countdown(Duration d) {
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  static String timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 7)   return '${dt.day}/${dt.month}/${dt.year}';
    if (diff.inDays > 0)   return '${diff.inDays}d ago';
    if (diff.inHours > 0)  return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  static String formatDateTime(DateTime dt) {
    final h = dt.hour;
    final m = dt.minute.toString().padLeft(2, '0');
    final p = h >= 12 ? 'PM' : 'AM';
    final hh = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$hh:$m $p · ${dt.day} ${_monthName(dt.month)}';
  }

  static String _monthName(int m) =>
      ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
       'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m];
}

// ─── Validators ───────────────────────────────────────────────────────────────
class Validators {
  Validators._();

  static String? phone(String? v) {
    if (v == null || v.isEmpty) return 'Phone number is required';
    final digits = v.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) return 'Enter a valid 10-digit number';
    if (!RegExp(r'^[6-9]').hasMatch(digits)) return 'Invalid Indian phone number';
    return null;
  }

  static String? otp(String? v) {
    if (v == null || v.length != 6) return 'Enter the 6-digit OTP';
    return null;
  }

  static String? required(String? v, {String field = 'This field'}) {
    if (v == null || v.trim().isEmpty) return '$field is required';
    return null;
  }

  static String? minLength(String? v, int min, {String field = 'This field'}) {
    if (v == null || v.length < min) return '$field must be at least $min characters';
    return null;
  }

  static String? amount(String? v) {
    if (v == null || v.isEmpty) return 'Amount is required';
    final val = double.tryParse(v);
    if (val == null) return 'Enter a valid amount';
    if (val <= 0) return 'Amount must be greater than 0';
    return null;
  }

  static String? upiId(String? v) {
    if (v == null || v.isEmpty) return 'UPI ID is required';
    if (!v.contains('@')) return 'Enter a valid UPI ID (e.g. name@bank)';
    return null;
  }
}

// ─── Number Formatting ────────────────────────────────────────────────────────
class NumberUtils {
  NumberUtils._();

  static String formatPrice(double amount) {
    if (amount >= 100000) return '₹${(amount / 100000).toStringAsFixed(1)}L';
    if (amount >= 1000)   return '₹${(amount / 1000).toStringAsFixed(1)}K';
    return '₹${amount.toStringAsFixed(0)}';
  }

  static String rating(double r) => r.toStringAsFixed(1);
}
