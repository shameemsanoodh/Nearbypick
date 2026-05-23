# NearbyPick Cloud Functions

Firebase Cloud Functions for NearbyPick hyperlocal marketplace platform.

## Functions

### 1. processBroadcast
**Trigger:** Firestore onCreate `/broadcasts/{broadcastId}`

**Purpose:** Process user search broadcasts with AI category detection and notify nearby merchants

**Flow:**
1. Receive broadcast creation event
2. Call OpenRouter API (Gemini 2.0 Flash) for AI category detection
3. Update broadcast with detected category, products, and keywords
4. Query Firestore for nearby verified merchants using geohash
5. Send FCM push notifications to all matching merchants
6. Schedule expiration check after 150 seconds

### 2. sendMerchantOffer
**Trigger:** Firestore onCreate `/merchantOffers/{offerId}`

**Purpose:** Broadcast targeted offers to relevant users

**Targeting Logic (3-tier priority):**
- **Tier 1:** Users with matching device brands/models
- **Tier 2:** Users with matching category preferences
- **Tier 3:** Users within broadcast radius

**Flow:**
1. Fetch all active users
2. Apply 3-tier targeting algorithm
3. Send FCM to all targeted users
4. Create notification documents
5. Update offer with targeted user IDs

### 3. autoUpdateShopStatus
**Trigger:** Cloud Scheduler (every 5 minutes)

**Purpose:** Automatically update shop open/closed status based on working hours

**Flow:**
1. Get current time and day
2. Query merchants with `isManualOverride == false`
3. Compare current time with shop hours
4. Update `isOpen` status accordingly

## Setup

### 1. Install Dependencies
```bash
cd functions
npm install
```

### 2. Configure Environment Variables
```bash
firebase functions:config:set openrouter.apikey="YOUR_OPENROUTER_API_KEY"
```

Or for local testing, create `.env`:
```
OPENROUTER_API_KEY=your_api_key_here
```

### 3. Deploy Functions
```bash
firebase deploy --only functions
```

Or deploy individual functions:
```bash
firebase deploy --only functions:processBroadcast
firebase deploy --only functions:sendMerchantOffer
firebase deploy --only functions:autoUpdateShopStatus
```

### 4. Set up Cloud Scheduler
The `autoUpdateShopStatus` function requires Cloud Scheduler to be enabled:
```bash
gcloud scheduler jobs create pubsub shop-status-update \
  --schedule="*/5 * * * *" \
  --topic=firebase-schedule-autoUpdateShopStatus \
  --message-body="{}"
```

## OpenRouter API Setup

1. Sign up at https://openrouter.ai/
2. Get API key from dashboard
3. Configure in Firebase:
   ```bash
   firebase functions:config:set openrouter.apikey="YOUR_KEY"
   ```
4. Model used: `google/gemini-2.0-flash-001`

## Testing

### Test processBroadcast locally
```bash
firebase emulators:start --only functions,firestore
# Then create a broadcast document in Firestore UI
```

### Test autoUpdateShopStatus manually
```bash
curl https://YOUR_PROJECT.cloudfunctions.net/triggerShopStatusUpdate
```

## Monitoring

View logs:
```bash
firebase functions:log
```

Or in Firebase Console: Functions → Logs

## Cost Optimization

- **processBroadcast:** ~$0.40 per 1M invocations + OpenRouter API costs
- **sendMerchantOffer:** ~$0.40 per 1M invocations
- **autoUpdateShopStatus:** ~$0.10 per day (288 invocations)

Total estimated: ~$5-10/month for moderate usage

## Geohash Implementation

Using `geofire-common` library for efficient geospatial queries:
- Calculates geohash query bounds for radius searches
- Filters results by actual distance using Haversine formula
- Supports dynamic radius (2-15 km)

## Error Handling

All functions include:
- Try-catch error handling
- Detailed console logging
- Graceful fallbacks (e.g., keyword-based category detection if OpenRouter fails)
- FCM error handling (continues even if some tokens fail)

## Security

- Functions run with admin privileges
- Firestore security rules restrict client access
- API keys stored in environment config, not in code
- Input validation for all external data
