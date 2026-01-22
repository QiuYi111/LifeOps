#!/bin/bash

# LifeOps App Icon Generator
# This script helps generate app icons for different platforms

set -e

echo "🎨 LifeOps App Icon Generator"
echo "================================"

# Check if ImageMagick is installed
if ! command -v convert &> /dev/null; then
    echo "❌ ImageMagick is not installed"
    echo ""
    echo "Install with:"
    echo "  macOS: brew install imagemagick"
    echo "  Ubuntu: sudo apt-get install imagemagick"
    echo "  Windows: Download from https://imagemagick.org/"
    exit 1
fi

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Create icon source if it doesn't exist
SOURCE_ICON="mobile_app/assets/app_icon_source.png"

if [ ! -f "$SOURCE_ICON" ]; then
    echo -e "${YELLOW}⚠️  Source icon not found at $SOURCE_ICON${NC}"
    echo ""
    echo "To generate app icons:"
    echo "1. Create a 1024x1024 PNG icon"
    echo "2. Save it as mobile_app/assets/app_icon_source.png"
    echo "3. Run this script again"
    echo ""
    echo "💡 Tip: Use free tools like Canva, Figma, or GIMP"

    # Create placeholder icon
    mkdir -p mobile_app/assets
    echo "Creating placeholder icon..."
    convert -size 1024x1024 xc:'#2196F3' \
        -gravity center \
        -pointsize 400 \
        -fill white \
        -annotate 0 'L' \
        -pointsize 100 \
        -annotate +0+150 'LifeOps' \
        "$SOURCE_ICON"
    echo -e "${GREEN}✓ Placeholder icon created${NC}"
fi

echo -e "${GREEN}✓ Source icon found${NC}"

# Generate Android icons
echo ""
echo "Generating Android icons..."
mkdir -p mobile_app/android/app/src/main/res/mipmap-hdpi
mkdir -p mobile_app/android/app/src/main/res/mipmap-mdpi
mkdir -p mobile_app/android/app/src/main/res/mipmap-xhdpi
mkdir -p mobile_app/android/app/src/main/res/mipmap-xxhdpi
mkdir -p mobile_app/android/app/src/main/res/mipmap-xxxhdpi

convert "$SOURCE_ICON" -resize 72x72 mobile_app/android/app/src/main/res/mipmap-hdpi/ic_launcher.png
convert "$SOURCE_ICON" -resize 48x48 mobile_app/android/app/src/main/res/mipmap-mdpi/ic_launcher.png
convert "$SOURCE_ICON" -resize 96x96 mobile_app/android/app/src/main/res/mipmap-xhdpi/ic_launcher.png
convert "$SOURCE_ICON" -resize 144x144 mobile_app/android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png
convert "$SOURCE_ICON" -resize 192x192 mobile_app/android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png

# Generate Android adaptive icons
echo "Generating Android adaptive icons..."
mkdir -p mobile_app/android/app/src/main/res/mipmap-anydpi-v26

# Background layer (white)
convert -size 108x108 xc:white mobile_app/android/app/src/main/res/mipmap-anydpi-v26/ic_launcher_background.xml 2>/dev/null || true

# Foreground layer
convert "$SOURCE_ICON" -resize 108x108 \
    \( +clone -alpha extract -blur 0x10 -threshold 50% -fill white -colorize 100% \) \
    -compose Over -composite \
    mobile_app/android/app/src/main/res/mipmap-anydpi-v26/ic_launcher_foreground.png

# Generate iOS icons
echo "Generating iOS icons..."
mkdir -p mobile_app/ios/Runner/Assets.xcassets/AppIcon.appiconset

convert "$SOURCE_ICON" -resize 180x180 mobile_app/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@3x.png
convert "$SOURCE_ICON" -resize 120x120 mobile_app/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-60x60@2x.png
convert "$SOURCE_ICON" -resize 76x76 mobile_app/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@2x.png
convert "$SOURCE_ICON" -resize 152x152 mobile_app/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-76x76@2x.png
convert "$SOURCE_ICON" -resize 40x40 mobile_app/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@2x.png
convert "$SOURCE_ICON" -resize 80x80 mobile_app/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-40x40@3x.png
convert "$SOURCE_ICON" -resize 29x29 mobile_app/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@1x.png
convert "$SOURCE_ICON" -resize 58x58 mobile_app/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@2x.png
convert "$SOURCE_ICON" -resize 87x87 mobile_app/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-29x29@3x.png

echo -e "${GREEN}✓ All icons generated successfully!${NC}"
echo ""
echo "📱 Next steps:"
echo "  1. Review the generated icons"
echo "  2. Run the app to see them in action"
echo "  3. Customize the source icon if needed"
