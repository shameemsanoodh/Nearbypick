#!/bin/bash
# NearbyPick Complete Project Generation Script
# This script generates all three Flutter applications with complete structure

set -e

echo "================================"
echo "🚀 NearbyPick Project Generator"
echo "================================"
echo ""

BASE_DIR="/home/user/nearbypick"
cd "$BASE_DIR"

# Function to create Flutter project
create_flutter_project() {
    local app_name=$1
    local package_name=$2
    local description=$3
    
    echo "📱 Creating $app_name..."
    
    if [ -d "$app_name" ]; then
        echo "   ⚠️  Directory exists, cleaning..."
        rm -rf "$app_name"
    fi
    
    cd "$BASE_DIR"
    flutter create "$app_name" \
        --org com.nearbypick \
        --project-name "${app_name}" \
        --description "$description" \
        --platforms android,ios,web
    
    echo "   ✅ $app_name created"
}

# Create all three apps
echo "Step 1: Creating Flutter projects..."
create_flutter_project "nearbypick_user" "com.nearbypick.user" "NearbyPick User App - Hyperlocal marketplace for customers"
create_flutter_project "nearbypick_merchant" "com.nearbypick.merchant" "NearbyPick Merchant App - Manage your shop"
create_flutter_project "nearbypick_admin" "com.nearbypick.admin" "NearbyPick Admin Panel - Platform administration"

echo ""
echo "Step 2: Copying shared code..."

# Create shared directory structure in each app
for app in nearbypick_user nearbypick_merchant nearbypick_admin; do
    mkdir -p "$BASE_DIR/$app/lib/core/constants"
    mkdir -p "$BASE_DIR/$app/lib/core/utils"
    mkdir -p "$BASE_DIR/$app/lib/core/models"
    
    # Copy shared files
    cp "$BASE_DIR/shared/constants.dart" "$BASE_DIR/$app/lib/core/constants/"
    cp "$BASE_DIR/shared/utils.dart" "$BASE_DIR/$app/lib/core/utils/"
    cp "$BASE_DIR/shared/models_user.dart" "$BASE_DIR/$app/lib/core/models/"
done

echo "   ✅ Shared code copied to all apps"

echo ""
echo "Step 3: Project structure created successfully!"
echo ""
echo "📋 Next Steps:"
echo "   1. Update pubspec.yaml files with dependencies"
echo "   2. Add Firebase configuration files"
echo "   3. Implement app-specific screens and logic"
echo "   4. Test each app independently"
echo ""
echo "🎯 Projects created at:"
echo "   - $BASE_DIR/nearbypick_user"
echo "   - $BASE_DIR/nearbypick_merchant"
echo "   - $BASE_DIR/nearbypick_admin"
echo ""
echo "================================"
