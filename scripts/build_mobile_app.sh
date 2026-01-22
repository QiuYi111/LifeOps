#!/bin/bash

# LifeOps Mobile App Build Script
# This script helps build the mobile app for Android and iOS

set -e

echo "🚀 LifeOps Mobile App Build Script"
echo "===================================="

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Check if Flutter is installed
if ! command -v flutter &> /dev/null; then
    echo -e "${RED}❌ Flutter is not installed${NC}"
    echo "Please install Flutter from https://flutter.dev"
    exit 1
fi

# Check Flutter version
FLUTTER_VERSION=$(flutter --version | head -n 1)
echo -e "${GREEN}✓ $FLUTTER_VERSION${NC}"

# Navigate to mobile app directory
cd "$(dirname "$0")/../mobile_app"

# Clean build
echo -e "\n${YELLOW}🧹 Cleaning build...${NC}"
flutter clean

# Get dependencies
echo -e "\n${YELLOW}📦 Installing dependencies...${NC}"
flutter pub get

# Check for issues
echo -e "\n${YELLOW}🔍 Running Flutter analyze...${NC}"
flutter analyze

# Build options
echo -e "\n${YELLOW}Select build target:${NC}"
echo "1) Android APK (Debug)"
echo "2) Android APK (Release)"
echo "3) Android App Bundle (Release)"
echo "4) iOS (Release)"
echo "5) All"
read -p "Enter choice (1-5): " choice

case $choice in
    1)
        echo -e "\n${GREEN}🤖 Building Android APK (Debug)...${NC}"
        flutter build apk --debug
        echo -e "${GREEN}✓ APK built: build/app/outputs/flutter-apk/app-debug.apk${NC}"
        ;;
    2)
        echo -e "\n${GREEN}🤖 Building Android APK (Release)...${NC}"
        flutter build apk --release
        echo -e "${GREEN}✓ APK built: build/app/outputs/flutter-apk/app-release.apk${NC}"
        ;;
    3)
        echo -e "\n${GREEN}🤖 Building Android App Bundle (Release)...${NC}"
        flutter build appbundle --release
        echo -e "${GREEN}✓ App Bundle built: build/app/outputs/bundle/release/app-release.aab${NC}"
        ;;
    4)
        if [[ "$OSTYPE" == "darwin"* ]]; then
            echo -e "\n${GREEN}🍎 Building iOS (Release)...${NC}"
            flutter build ios --release
            echo -e "${GREEN}✓ iOS built. Open ios/Runner.xcworkspace in Xcode to archive${NC}"
        else
            echo -e "${RED}❌ iOS builds can only be created on macOS${NC}"
            exit 1
        fi
        ;;
    5)
        echo -e "\n${GREEN}🔨 Building all targets...${NC}"

        # Android APK
        echo -e "\n${YELLOW}Building Android APK...${NC}"
        flutter build apk --release

        # Android App Bundle
        echo -e "\n${YELLOW}Building Android App Bundle...${NC}"
        flutter build appbundle --release

        # iOS (macOS only)
        if [[ "$OSTYPE" == "darwin"* ]]; then
            echo -e "\n${YELLOW}Building iOS...${NC}"
            flutter build ios --release
        fi

        echo -e "\n${GREEN}✓ All builds complete!${NC}"
        echo "Android APK: build/app/outputs/flutter-apk/app-release.apk"
        echo "Android Bundle: build/app/outputs/bundle/release/app-release.aab"
        if [[ "$OSTYPE" == "darwin"* ]]; then
            echo "iOS: Open ios/Runner.xcworkspace in Xcode"
        fi
        ;;
    *)
        echo -e "${RED}❌ Invalid choice${NC}"
        exit 1
        ;;
esac

echo -e "\n${GREEN}✅ Build complete!${NC}"
echo ""
echo "📱 Next steps:"
echo "  - Install the app on your device"
echo "  - Open the app and add a calendar in Settings"
echo "  - Sync your tasks with CalDAV"
echo ""
echo "📚 Documentation: docs/MOBILE_APP_QUICKSTART.md"
