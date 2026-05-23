# NearbyPick Firebase Setup Guide

## Prerequisites

1. **Firebase Project**: Create a new Firebase project at https://console.firebase.google.com/
2. **Enable Services**:
   - Authentication (Phone Auth)
   - Cloud Firestore
   - Cloud Storage
   - Cloud Functions
   - Firebase Messaging (FCM)

## Required Configuration Files

### 1. Firebase Admin SDK Key
- Go to Project Settings → Service Accounts
- Select **Python** as Admin SDK language
- Click "Generate new private key"
- Save as `/opt/flutter/firebase-admin-sdk.json`

### 2. Google Services JSON Files
Create three separate apps in Firebase Console:

**User App**: `com.nearbypick.user`
- Download `google-services.json`
- Place at `/opt/flutter/google-services-user.json`

**Merchant App**: `com.nearbypick.merchant`
- Download `google-services.json`
- Place at `/opt/flutter/google-services-merchant.json`

**Admin Panel**: Web app configuration
- Register web app in Firebase Console
- Get configuration object
- Will be added to `firebase_options.dart`

## Firestore Database Structure

### Collections

1. `/users/{userId}` - User and merchant profiles
2. `/merchants/{merchantId}` - Shop details
3. `/broadcasts/{broadcastId}` - Search broadcasts
4. `/broadcastResponses/{responseId}` - Merchant responses
5. `/reservations/{reservationId}` - Product reservations
6. `/merchantOffers/{offerId}` - Targeted offers
7. `/notifications/{notificationId}` - Push notifications
8. `/admin/config/main` - App configuration

## Cloud Functions

Three functions required:

1. **processBroadcast** - AI category detection + merchant notification
2. **sendMerchantOffer** - Targeted offer broadcasting
3. **autoUpdateShopStatus** - Scheduled shop open/close automation

## OpenRouter API Setup

For AI category detection:
- Sign up at https://openrouter.ai/
- Get API key
- Add to Cloud Functions environment: `OPENROUTER_API_KEY`
- Model used: `google/gemini-2.0-flash-001`

## Security Rules

Development-friendly rules provided in `firestore.rules`
**IMPORTANT**: Update for production with proper security

## Setup Script

Run: `python3 setup_firebase_schema.py`

This will:
- Create all collections
- Initialize admin config
- Set up 20 Indian product categories
- Create sample data for testing
