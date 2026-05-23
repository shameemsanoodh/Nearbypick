import 'package:flutter/material.dart';

// ─── Category Model ───────────────────────────────────────────────────────────
class AppCategory {
  final String id;
  final String name;
  final IconData icon;
  final Color color;

  const AppCategory({required this.id, required this.name, required this.icon, required this.color});
}

// ─── 20 Indian Categories ─────────────────────────────────────────────────────
class AppCategories {
  AppCategories._();

  static const List<AppCategory> all = [
    AppCategory(id:'groceries',            name:'Groceries',             icon:Icons.shopping_basket,  color:Color(0xFF22C55E)),
    AppCategory(id:'vegetables_fruits',    name:'Vegetables & Fruits',   icon:Icons.eco,              color:Color(0xFF16A34A)),
    AppCategory(id:'dairy_eggs',           name:'Dairy & Eggs',          icon:Icons.egg_alt,          color:Color(0xFFFBBF24)),
    AppCategory(id:'meat_seafood',         name:'Meat & Seafood',        icon:Icons.set_meal,         color:Color(0xFFEF4444)),
    AppCategory(id:'mobile_electronics',   name:'Mobile & Electronics',  icon:Icons.smartphone,       color:Color(0xFF3B82F6)),
    AppCategory(id:'hardware_tools',       name:'Hardware & Tools',      icon:Icons.hardware,         color:Color(0xFF78716C)),
    AppCategory(id:'pharmacy_health',      name:'Pharmacy & Health',     icon:Icons.local_pharmacy,   color:Color(0xFFEC4899)),
    AppCategory(id:'clothing_fashion',     name:'Clothing & Fashion',    icon:Icons.checkroom,        color:Color(0xFFA855F7)),
    AppCategory(id:'stationery_books',     name:'Stationery & Books',    icon:Icons.menu_book,        color:Color(0xFFF97316)),
    AppCategory(id:'home_kitchen',         name:'Home & Kitchen',        icon:Icons.kitchen,          color:Color(0xFF06B6D4)),
    AppCategory(id:'furniture',            name:'Furniture',             icon:Icons.chair,            color:Color(0xFFD97706)),
    AppCategory(id:'automobile_parts',     name:'Automobile Parts',      icon:Icons.car_repair,       color:Color(0xFF64748B)),
    AppCategory(id:'bakery_sweets',        name:'Bakery & Sweets',       icon:Icons.cake,             color:Color(0xFFF472B6)),
    AppCategory(id:'restaurants_food',     name:'Restaurants & Food',    icon:Icons.restaurant,       color:Color(0xFFEF4444)),
    AppCategory(id:'salon_beauty',         name:'Salon & Beauty',        icon:Icons.content_cut,      color:Color(0xFF8B5CF6)),
    AppCategory(id:'sports_fitness',       name:'Sports & Fitness',      icon:Icons.fitness_center,   color:Color(0xFF10B981)),
    AppCategory(id:'baby_kids',            name:'Baby & Kids',           icon:Icons.child_care,       color:Color(0xFFFB923C)),
    AppCategory(id:'jewellery',            name:'Jewellery',             icon:Icons.diamond,          color:Color(0xFFF59E0B)),
    AppCategory(id:'pet_supplies',         name:'Pet Supplies',          icon:Icons.pets,             color:Color(0xFF84CC16)),
    AppCategory(id:'agricultural_supplies',name:'Agricultural Supplies', icon:Icons.agriculture,      color:Color(0xFF15803D)),
  ];

  static AppCategory? byId(String id) {
    try { return all.firstWhere((c) => c.id == id); } catch (_) { return null; }
  }

  static String nameById(String id) => byId(id)?.name ?? id;
}

// ─── Misc lists ───────────────────────────────────────────────────────────────
class AppConstants {
  AppConstants._();

  static const List<String> deviceBrands = [
    'Apple','Samsung','Google','OnePlus','Xiaomi','Vivo','Oppo','Realme','Motorola','Nokia','Other',
  ];

  static const List<String> popularApps = [
    'Swiggy','Zomato','Amazon','Flipkart','Meesho','BigBasket',
    'Dunzo','Blinkit','Zepto','PhonePe','Paytm','Google Pay','Other',
  ];

  static const List<String> weekDays = ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'];

  static const String countryCode = '+91';
  static const int broadcastTimeoutSec = 150;
  static const int freeRadiusMax   = 5;
  static const int premiumRadiusMax = 15;
  static const int freeRadiusMin   = 2;
}
