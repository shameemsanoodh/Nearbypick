const functions = require('firebase-functions');
const admin = require('firebase-admin');
const axios = require('axios');
const geofireCommon = require('geofire-common');

admin.initializeApp();
const db = admin.firestore();

// ============================================================================
// Function 1: Process Broadcast - AI Category Detection + Merchant Notification
// ============================================================================

exports.processBroadcast = functions.firestore
  .document('broadcasts/{broadcastId}')
  .onCreate(async (snap, context) => {
    const broadcastId = context.params.broadcastId;
    const broadcast = snap.data();
    
    console.log(`Processing broadcast ${broadcastId}: ${broadcast.userQuery}`);
    
    try {
      // Step 1: Call OpenRouter API for AI category detection
      const aiResult = await detectCategoryWithAI(broadcast.userQuery);
      
      // Step 2: Update broadcast with detected values
      await snap.ref.update({
        detectedCategory: aiResult.category,
        detectedProducts: aiResult.products,
        keywords: aiResult.keywords,
      });
      
      console.log(`AI detected category: ${aiResult.category}`);
      
      // Step 3: Find matching merchants using geohash
      const matchingMerchants = await findNearbyMerchants(
        broadcast.userLocation,
        broadcast.radius,
        aiResult.category
      );
      
      console.log(`Found ${matchingMerchants.length} matching merchants`);
      
      // Step 4: Send FCM notifications to merchants
      const notifiedMerchantIds = [];
      const fcmPromises = [];
      
      for (const merchant of matchingMerchants) {
        if (merchant.fcmToken) {
          const message = {
            token: merchant.fcmToken,
            notification: {
              title: '🔔 New Request Nearby',
              body: `Someone is looking for ${aiResult.category} near you: "${broadcast.userQuery}"`,
            },
            data: {
              broadcastId: broadcastId,
              type: 'new_request',
              category: aiResult.category,
            },
            android: {
              priority: 'high',
              notification: {
                sound: 'default',
                channelId: 'merchant_requests',
              },
            },
          };
          
          fcmPromises.push(
            admin.messaging().send(message)
              .then(() => {
                notifiedMerchantIds.push(merchant.merchantId);
                console.log(`Notified merchant: ${merchant.shopName}`);
              })
              .catch(err => console.error(`FCM error for ${merchant.merchantId}:`, err))
          );
          
          // Also create notification document
          await db.collection('notifications').add({
            userId: merchant.userId,
            type: 'new_request',
            title: '🔔 New Request Nearby',
            body: `Someone is looking for ${aiResult.category} near you: "${broadcast.userQuery}"`,
            imageUrl: '',
            data: {
              broadcastId: broadcastId,
              category: aiResult.category,
            },
            isRead: false,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
          });
        }
      }
      
      await Promise.all(fcmPromises);
      
      // Step 5: Update broadcast with notified merchants
      await snap.ref.update({
        notifiedMerchants: notifiedMerchantIds,
      });
      
      // Step 6: Schedule expiration check (150 seconds)
      setTimeout(async () => {
        await checkBroadcastExpiration(broadcastId, broadcast.userId);
      }, 150000);
      
      return { success: true, notifiedCount: notifiedMerchantIds.length };
      
    } catch (error) {
      console.error('Error processing broadcast:', error);
      await snap.ref.update({
        status: 'error',
        errorMessage: error.message,
      });
      throw error;
    }
  });

// Helper: AI Category Detection using OpenRouter
async function detectCategoryWithAI(userQuery) {
  const OPENROUTER_API_KEY = functions.config().openrouter?.apikey || process.env.OPENROUTER_API_KEY;
  
  if (!OPENROUTER_API_KEY) {
    console.warn('OpenRouter API key not configured, using fallback detection');
    return fallbackCategoryDetection(userQuery);
  }
  
  const CATEGORIES = [
    "Groceries", "Vegetables & Fruits", "Dairy & Eggs", "Meat & Seafood",
    "Mobile & Electronics", "Hardware & Tools", "Pharmacy & Health",
    "Clothing & Fashion", "Stationery & Books", "Home & Kitchen",
    "Furniture", "Automobile Parts", "Bakery & Sweets", "Restaurants & Food",
    "Salon & Beauty", "Sports & Fitness", "Baby & Kids", "Jewellery",
    "Pet Supplies", "Agricultural Supplies"
  ];
  
  try {
    const response = await axios.post(
      'https://openrouter.ai/api/v1/chat/completions',
      {
        model: 'google/gemini-2.0-flash-001',
        messages: [
          {
            role: 'system',
            content: `You are a product category classifier for Indian local shops. Given a user search query, return ONLY a JSON object with this exact structure:
{
  "category": "string (one of the 20 categories)",
  "products": ["array of specific product names mentioned"],
  "keywords": ["array of search keywords"]
}

Available categories: ${CATEGORIES.join(', ')}

Return valid JSON only, no markdown or explanation.`
          },
          {
            role: 'user',
            content: userQuery
          }
        ]
      },
      {
        headers: {
          'Authorization': `Bearer ${OPENROUTER_API_KEY}`,
          'Content-Type': 'application/json',
        }
      }
    );
    
    const content = response.data.choices[0].message.content;
    // Parse JSON from response (may have markdown code blocks)
    const jsonMatch = content.match(/\{[\s\S]*\}/);
    if (jsonMatch) {
      const result = JSON.parse(jsonMatch[0]);
      return {
        category: normalizeCategory(result.category),
        products: result.products || [],
        keywords: result.keywords || [],
      };
    }
    
    throw new Error('Invalid AI response format');
    
  } catch (error) {
    console.error('OpenRouter API error:', error.message);
    return fallbackCategoryDetection(userQuery);
  }
}

// Fallback category detection (keyword matching)
function fallbackCategoryDetection(query) {
  const lowerQuery = query.toLowerCase();
  
  const categoryKeywords = {
    'mobile_electronics': ['phone', 'mobile', 'iphone', 'samsung', 'pixel', 'electronics', 'laptop', 'tv'],
    'groceries': ['grocery', 'groceries', 'rice', 'flour', 'dal', 'oil', 'masala'],
    'vegetables_fruits': ['vegetable', 'fruit', 'tomato', 'potato', 'apple', 'banana'],
    'dairy_eggs': ['milk', 'curd', 'yogurt', 'cheese', 'egg', 'butter', 'paneer'],
    'restaurants_food': ['food', 'restaurant', 'biryani', 'pizza', 'burger', 'meal'],
    'pharmacy_health': ['medicine', 'pharmacy', 'tablet', 'capsule', 'health'],
    'clothing_fashion': ['clothes', 'shirt', 'jeans', 'saree', 'kurti', 'fashion'],
    'hardware_tools': ['hardware', 'tools', 'hammer', 'screwdriver', 'paint'],
  };
  
  for (const [category, keywords] of Object.entries(categoryKeywords)) {
    if (keywords.some(keyword => lowerQuery.includes(keyword))) {
      return {
        category: category,
        products: [query],
        keywords: keywords.filter(k => lowerQuery.includes(k)),
      };
    }
  }
  
  return {
    category: 'groceries',
    products: [query],
    keywords: [query],
  };
}

// Normalize category name to ID format
function normalizeCategory(categoryName) {
  return categoryName.toLowerCase()
    .replace(/\s+/g, '_')
    .replace(/&/g, '')
    .replace(/__+/g, '_');
}

// Helper: Find nearby merchants using geohash
async function findNearbyMerchants(userLocation, radiusKm, category) {
  const center = [userLocation.latitude, userLocation.longitude];
  const radiusM = radiusKm * 1000; // Convert to meters
  
  // Calculate geohash query bounds
  const bounds = geofireCommon.geohashQueryBounds(center, radiusM);
  const promises = [];
  
  for (const b of bounds) {
    const q = db.collection('merchants')
      .where('isVerified', '==', true)
      .where('categories', 'array-contains', category)
      .orderBy('geohash')
      .startAt(b[0])
      .endAt(b[1]);
    
    promises.push(q.get());
  }
  
  const snapshots = await Promise.all(promises);
  const matchingMerchants = [];
  
  for (const snap of snapshots) {
    for (const doc of snap.docs) {
      const merchant = doc.data();
      const merchantLocation = [merchant.location.latitude, merchant.location.longitude];
      
      // Calculate actual distance
      const distanceKm = geofireCommon.distanceBetween(merchantLocation, center);
      
      if (distanceKm <= radiusKm) {
        matchingMerchants.push({
          merchantId: doc.id,
          ...merchant,
          distance: distanceKm,
        });
      }
    }
  }
  
  return matchingMerchants;
}

// Helper: Check broadcast expiration
async function checkBroadcastExpiration(broadcastId, userId) {
  const broadcastRef = db.collection('broadcasts').doc(broadcastId);
  const doc = await broadcastRef.get();
  
  if (!doc.exists) return;
  
  const broadcast = doc.data();
  
  // Check if still active
  if (broadcast.status === 'active') {
    // Check if any merchants accepted
    if (!broadcast.acceptedMerchants || broadcast.acceptedMerchants.length === 0) {
      await broadcastRef.update({
        status: 'expired',
      });
      
      // Notify user
      const userDoc = await db.collection('users').doc(userId).get();
      if (userDoc.exists && userDoc.data().fcmToken) {
        await admin.messaging().send({
          token: userDoc.data().fcmToken,
          notification: {
            title: '⏱️ Search Expired',
            body: 'No shops responded to your search. Try again with a wider radius.',
          },
          data: {
            broadcastId: broadcastId,
            type: 'broadcast_expired',
          },
        });
      }
      
      await db.collection('notifications').add({
        userId: userId,
        type: 'broadcast_expired',
        title: '⏱️ Search Expired',
        body: 'No shops responded to your search. Try again with a wider radius.',
        imageUrl: '',
        data: { broadcastId },
        isRead: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  }
}

// ============================================================================
// Function 2: Send Merchant Offer - Targeted Broadcasting
// ============================================================================

exports.sendMerchantOffer = functions.firestore
  .document('merchantOffers/{offerId}')
  .onCreate(async (snap, context) => {
    const offer = snap.data();
    const merchantLocation = [offer.merchantLocation.latitude, offer.merchantLocation.longitude];
    const radiusM = offer.broadcastRadius * 1000;
    
    console.log(`Processing merchant offer: ${offer.title}`);
    
    try {
      // Get all users for targeting
      const usersSnapshot = await db.collection('users')
        .where('role', '==', 'user')
        .where('isActive', '==', true)
        .get();
      
      const targetedUsers = new Set();
      
      for (const userDoc of usersSnapshot.docs) {
        const user = userDoc.data();
        const userId = userDoc.id;
        const userLocation = [user.location.latitude, user.location.longitude];
        const distance = geofireCommon.distanceBetween(merchantLocation, userLocation);
        
        // Tier 1: Device matching (highest priority)
        if (offer.targetDeviceBrands && offer.targetDeviceBrands.length > 0) {
          const userDeviceBrands = (user.allDevices || []).map(d => d.brand);
          if (offer.targetDeviceBrands.some(brand => userDeviceBrands.includes(brand))) {
            targetedUsers.add(userId);
            continue;
          }
        }
        
        if (offer.targetProducts && offer.targetProducts.length > 0) {
          const userDeviceModels = (user.allDevices || []).map(d => `${d.brand} ${d.model}`);
          if (offer.targetProducts.some(product => 
            userDeviceModels.some(model => model.includes(product))
          )) {
            targetedUsers.add(userId);
            continue;
          }
        }
        
        // Tier 2: Category preferences
        if (offer.targetCategories && offer.targetCategories.length > 0) {
          const userPrefs = user.categoryPreferences || [];
          if (offer.targetCategories.some(cat => userPrefs.includes(cat))) {
            targetedUsers.add(userId);
            continue;
          }
        }
        
        // Tier 3: Within broadcast radius
        if (distance <= offer.broadcastRadius) {
          targetedUsers.add(userId);
        }
      }
      
      console.log(`Targeting ${targetedUsers.size} users for offer`);
      
      // Send FCM to all targeted users
      const fcmPromises = [];
      const targetedUserIds = Array.from(targetedUsers);
      
      for (const userId of targetedUserIds) {
        const userDoc = await db.collection('users').doc(userId).get();
        const user = userDoc.data();
        
        if (user.fcmToken) {
          const message = {
            token: user.fcmToken,
            notification: {
              title: `🎁 ${offer.title}`,
              body: offer.description,
            },
            data: {
              offerId: snap.id,
              type: 'offer_received',
              merchantId: offer.merchantId,
            },
          };
          
          fcmPromises.push(
            admin.messaging().send(message).catch(err => 
              console.error(`FCM error for user ${userId}:`, err)
            )
          );
        }
        
        // Create notification document
        await db.collection('notifications').add({
          userId: userId,
          type: 'offer_received',
          title: `🎁 ${offer.title}`,
          body: offer.description,
          imageUrl: '',
          data: {
            offerId: snap.id,
            merchantId: offer.merchantId,
          },
          isRead: false,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      }
      
      await Promise.all(fcmPromises);
      
      // Update offer with targeted user IDs
      await snap.ref.update({
        targetedUserIds: targetedUserIds,
        broadcastedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      
      return { success: true, targetedCount: targetedUserIds.length };
      
    } catch (error) {
      console.error('Error sending merchant offer:', error);
      throw error;
    }
  });

// ============================================================================
// Function 3: Auto Update Shop Status - Scheduled (every 5 minutes)
// ============================================================================

exports.autoUpdateShopStatus = functions.pubsub
  .schedule('every 5 minutes')
  .onRun(async (context) => {
    console.log('Running scheduled shop status update');
    
    const now = new Date();
    const currentTime = `${now.getHours().toString().padStart(2, '0')}:${now.getMinutes().toString().padStart(2, '0')}`;
    const currentDay = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'][now.getDay()];
    
    try {
      const merchantsSnapshot = await db.collection('merchants')
        .where('isManualOverride', '==', false)
        .get();
      
      const updatePromises = [];
      
      for (const doc of merchantsSnapshot.docs) {
        const merchant = doc.data();
        const isWorkingDay = merchant.workingDays.includes(currentDay);
        const isWithinHours = currentTime >= merchant.openingTime && currentTime <= merchant.closingTime;
        const shouldBeOpen = isWorkingDay && isWithinHours;
        
        if (merchant.isOpen !== shouldBeOpen) {
          updatePromises.push(
            doc.ref.update({
              isOpen: shouldBeOpen,
            })
          );
          console.log(`Updated ${merchant.shopName}: isOpen = ${shouldBeOpen}`);
        }
      }
      
      await Promise.all(updatePromises);
      console.log(`Updated ${updatePromises.length} merchant statuses`);
      
      return { updated: updatePromises.length };
      
    } catch (error) {
      console.error('Error updating shop statuses:', error);
      throw error;
    }
  });

// ============================================================================
// Additional Helper Functions
// ============================================================================

// HTTP Function: Manually trigger shop status update (for testing)
exports.triggerShopStatusUpdate = functions.https.onRequest(async (req, res) => {
  try {
    await autoUpdateShopStatus.run({});
    res.json({ success: true, message: 'Shop status update triggered' });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});
