#!/usr/bin/env python3
"""
NearbyPick Firebase Schema Setup Script
Initializes Firestore collections, admin config, and sample data
"""

import sys
import json
from datetime import datetime, timedelta

try:
    import firebase_admin
    from firebase_admin import credentials, firestore
    print("✅ firebase-admin imported successfully")
except ImportError as e:
    print(f"❌ Failed to import firebase-admin: {e}")
    print("📦 INSTALLATION REQUIRED:")
    print("pip install firebase-admin==7.1.0")
    sys.exit(1)

# Initialize Firebase Admin SDK
try:
    cred = credentials.Certificate("/opt/flutter/firebase-admin-sdk.json")
    firebase_admin.initialize_app(cred)
    db = firestore.client()
    print("✅ Firebase Admin SDK initialized")
except Exception as e:
    print(f"❌ Failed to initialize Firebase: {e}")
    print("📌 Please ensure /opt/flutter/firebase-admin-sdk.json exists")
    sys.exit(1)

# 20 Indian Product Categories
CATEGORIES = [
    {"id": "groceries", "name": "Groceries", "icon": "shopping_basket", "color": "#22C55E"},
    {"id": "vegetables_fruits", "name": "Vegetables & Fruits", "icon": "eco", "color": "#16A34A"},
    {"id": "dairy_eggs", "name": "Dairy & Eggs", "icon": "egg_alt", "color": "#FBBF24"},
    {"id": "meat_seafood", "name": "Meat & Seafood", "icon": "set_meal", "color": "#EF4444"},
    {"id": "mobile_electronics", "name": "Mobile & Electronics", "icon": "smartphone", "color": "#3B82F6"},
    {"id": "hardware_tools", "name": "Hardware & Tools", "icon": "hardware", "color": "#78716C"},
    {"id": "pharmacy_health", "name": "Pharmacy & Health", "icon": "local_pharmacy", "color": "#EC4899"},
    {"id": "clothing_fashion", "name": "Clothing & Fashion", "icon": "checkroom", "color": "#A855F7"},
    {"id": "stationery_books", "name": "Stationery & Books", "icon": "menu_book", "color": "#F97316"},
    {"id": "home_kitchen", "name": "Home & Kitchen", "icon": "kitchen", "color": "#06B6D4"},
    {"id": "furniture", "name": "Furniture", "icon": "chair", "color": "#D97706"},
    {"id": "automobile_parts", "name": "Automobile Parts", "icon": "car_repair", "color": "#64748B"},
    {"id": "bakery_sweets", "name": "Bakery & Sweets", "icon": "cake", "color": "#F472B6"},
    {"id": "restaurants_food", "name": "Restaurants & Food", "icon": "restaurant", "color": "#EF4444"},
    {"id": "salon_beauty", "name": "Salon & Beauty", "icon": "content_cut", "color": "#8B5CF6"},
    {"id": "sports_fitness", "name": "Sports & Fitness", "icon": "fitness_center", "color": "#10B981"},
    {"id": "baby_kids", "name": "Baby & Kids", "icon": "child_care", "color": "#FB923C"},
    {"id": "jewellery", "name": "Jewellery", "icon": "diamond", "color": "#F59E0B"},
    {"id": "pet_supplies", "name": "Pet Supplies", "icon": "pets", "color": "#84CC16"},
    {"id": "agricultural_supplies", "name": "Agricultural Supplies", "icon": "agriculture", "color": "#15803D"},
]

def setup_admin_config():
    """Initialize admin configuration document"""
    print("\n📋 Setting up admin configuration...")
    
    config_data = {
        "defaultSearchRadius": 3,
        "premiumSearchRadius": 15,
        "broadcastTimeoutSeconds": 150,
        "normalRadiusMin": 2,
        "normalRadiusMax": 5,
        "premiumRadiusMax": 15,
        "categories": CATEGORIES,
        "maintenanceMode": False,
        "createdAt": firestore.SERVER_TIMESTAMP,
        "updatedAt": firestore.SERVER_TIMESTAMP,
    }
    
    db.collection("admin").document("config").collection("main").document("settings").set(config_data)
    print("✅ Admin config created")

def create_sample_users():
    """Create sample user accounts"""
    print("\n👥 Creating sample users...")
    
    sample_users = [
        {
            "userId": "user_sample_001",
            "name": "Rajesh Kumar",
            "phone": "+919876543210",
            "photoUrl": "",
            "role": "user",
            "fcmToken": "",
            "isPremium": False,
            "location": firestore.GeoPoint(28.6139, 77.2090),  # Delhi
            "address": "Connaught Place, New Delhi",
            "city": "Delhi",
            "deviceBrand": "Samsung",
            "deviceModel": "Galaxy S24",
            "allDevices": [
                {"brand": "Samsung", "model": "Galaxy S24", "isPersonal": True}
            ],
            "categoryPreferences": ["mobile_electronics", "groceries", "restaurants_food"],
            "searchRadius": 3,
            "isActive": True,
            "createdAt": firestore.SERVER_TIMESTAMP,
        },
        {
            "userId": "user_sample_002",
            "name": "Priya Sharma",
            "phone": "+919876543211",
            "photoUrl": "",
            "role": "user",
            "fcmToken": "",
            "isPremium": True,
            "location": firestore.GeoPoint(19.0760, 72.8777),  # Mumbai
            "address": "Bandra West, Mumbai",
            "city": "Mumbai",
            "deviceBrand": "Apple",
            "deviceModel": "iPhone 15",
            "allDevices": [
                {"brand": "Apple", "model": "iPhone 15", "isPersonal": True}
            ],
            "categoryPreferences": ["clothing_fashion", "salon_beauty", "bakery_sweets"],
            "searchRadius": 10,
            "isActive": True,
            "createdAt": firestore.SERVER_TIMESTAMP,
        },
    ]
    
    for user in sample_users:
        db.collection("users").document(user["userId"]).set(user)
        print(f"  ✓ Created user: {user['name']}")

def create_sample_merchants():
    """Create sample merchant shops"""
    print("\n🏪 Creating sample merchants...")
    
    sample_merchants = [
        {
            "merchantId": "merchant_001",
            "userId": "user_merchant_001",
            "shopName": "TechWorld Electronics",
            "ownerName": "Amit Patel",
            "phone": "+919876543220",
            "coverImageUrl": "",
            "logoUrl": "",
            "description": "Your trusted mobile and electronics shop",
            "categories": ["mobile_electronics"],
            "productTags": ["iPhone", "Samsung Galaxy", "OnePlus", "Pixel", "CCTV"],
            "openingTime": "10:00",
            "closingTime": "21:00",
            "workingDays": ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat"],
            "shopLocationUrl": "https://maps.google.com/?q=28.6139,77.2090",
            "location": firestore.GeoPoint(28.6139, 77.2090),
            "address": "Shop 12, Connaught Place, New Delhi",
            "city": "Delhi",
            "upiId": "techworld@paytm",
            "upiName": "TechWorld Electronics",
            "isOpen": True,
            "isManualOverride": False,
            "isVerified": True,
            "rating": 4.5,
            "totalReviews": 120,
            "fcmToken": "",
            "geohash": "ttcyqh",
            "isPremium": False,
            "createdAt": firestore.SERVER_TIMESTAMP,
        },
        {
            "merchantId": "merchant_002",
            "userId": "user_merchant_002",
            "shopName": "Fresh Mart Groceries",
            "ownerName": "Suresh Reddy",
            "phone": "+919876543221",
            "coverImageUrl": "",
            "logoUrl": "",
            "description": "Fresh groceries and daily essentials",
            "categories": ["groceries", "vegetables_fruits", "dairy_eggs"],
            "productTags": ["Fruits", "Vegetables", "Milk", "Bread", "Rice"],
            "openingTime": "07:00",
            "closingTime": "22:00",
            "workingDays": ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"],
            "shopLocationUrl": "https://maps.google.com/?q=28.6140,77.2095",
            "location": firestore.GeoPoint(28.6140, 77.2095),
            "address": "Block A, Rajendra Place, New Delhi",
            "city": "Delhi",
            "upiId": "freshmart@upi",
            "upiName": "Fresh Mart",
            "isOpen": True,
            "isManualOverride": False,
            "isVerified": True,
            "rating": 4.7,
            "totalReviews": 350,
            "fcmToken": "",
            "geohash": "ttcyqh",
            "isPremium": True,
            "createdAt": firestore.SERVER_TIMESTAMP,
        },
        {
            "merchantId": "merchant_003",
            "userId": "user_merchant_003",
            "shopName": "Style Hub Fashion",
            "ownerName": "Neha Gupta",
            "phone": "+919876543222",
            "coverImageUrl": "",
            "logoUrl": "",
            "description": "Trendy clothing and fashion accessories",
            "categories": ["clothing_fashion"],
            "productTags": ["Jeans", "T-Shirts", "Sarees", "Kurtis", "Ethnic Wear"],
            "openingTime": "11:00",
            "closingTime": "20:00",
            "workingDays": ["Tue", "Wed", "Thu", "Fri", "Sat", "Sun"],
            "shopLocationUrl": "https://maps.google.com/?q=19.0760,72.8777",
            "location": firestore.GeoPoint(19.0760, 72.8777),
            "address": "Bandra West, Mumbai",
            "city": "Mumbai",
            "upiId": "stylehub@paytm",
            "upiName": "Style Hub",
            "isOpen": True,
            "isManualOverride": False,
            "isVerified": True,
            "rating": 4.3,
            "totalReviews": 89,
            "fcmToken": "",
            "geohash": "te7n2y",
            "isPremium": False,
            "createdAt": firestore.SERVER_TIMESTAMP,
        },
    ]
    
    for merchant in sample_merchants:
        db.collection("merchants").document(merchant["merchantId"]).set(merchant)
        print(f"  ✓ Created merchant: {merchant['shopName']}")

def create_firestore_indexes():
    """Instructions for creating required Firestore indexes"""
    print("\n📊 Firestore Composite Indexes Required:")
    print("  Please create these indexes manually in Firebase Console:")
    print("  ")
    print("  Collection: broadcasts")
    print("    - notifiedMerchants (ARRAY) + status (ASC) + createdAt (DESC)")
    print("  ")
    print("  Collection: merchants")
    print("    - isVerified (ASC) + geohash (ASC) + categories (ARRAY)")
    print("  ")
    print("  Collection: merchantOffers")
    print("    - targetedUserIds (ARRAY) + validTill (ASC)")
    print("  ")
    print("  🔗 Go to: Firebase Console → Firestore → Indexes")

def main():
    """Main setup function"""
    print("=" * 60)
    print("🚀 NearbyPick Firebase Schema Setup")
    print("=" * 60)
    
    try:
        setup_admin_config()
        create_sample_users()
        create_sample_merchants()
        create_firestore_indexes()
        
        print("\n" + "=" * 60)
        print("✅ Firebase schema setup completed successfully!")
        print("=" * 60)
        print("\n📝 Next Steps:")
        print("  1. Deploy Cloud Functions (see functions/README.md)")
        print("  2. Create Firestore indexes as listed above")
        print("  3. Configure Firebase Authentication (Phone Auth)")
        print("  4. Add google-services.json files to Flutter apps")
        print("  5. Set OPENROUTER_API_KEY in Cloud Functions")
        
    except Exception as e:
        print(f"\n❌ Error during setup: {e}")
        sys.exit(1)

if __name__ == "__main__":
    main()
