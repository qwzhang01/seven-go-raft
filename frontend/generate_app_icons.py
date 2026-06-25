#!/usr/bin/env python3
"""
Generate all required app icon sizes for iOS and Android from the original logo.
"""

import os
from PIL import Image

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
SOURCE_LOGO = os.path.join(BASE_DIR, "assets/images/logo.png")

# ─── iOS AppIcon sizes ───
# Based on Contents.json in AppIcon.appiconset
IOS_ICONS = [
    # (filename, size_px)
    ("Icon-App-20x20@1x.png", 20),
    ("Icon-App-20x20@2x.png", 40),
    ("Icon-App-20x20@3x.png", 60),
    ("Icon-App-29x29@1x.png", 29),
    ("Icon-App-29x29@2x.png", 58),
    ("Icon-App-29x29@3x.png", 87),
    ("Icon-App-40x40@1x.png", 40),
    ("Icon-App-40x40@2x.png", 80),
    ("Icon-App-40x40@3x.png", 120),
    ("Icon-App-60x60@2x.png", 120),
    ("Icon-App-60x60@3x.png", 180),
    ("Icon-App-76x76@1x.png", 76),
    ("Icon-App-76x76@2x.png", 152),
    ("Icon-App-83.5x83.5@2x.png", 167),
    ("Icon-App-1024x1024@1x.png", 1024),
]

IOS_OUTPUT_DIR = os.path.join(
    BASE_DIR, "ios/Runner/Assets.xcassets/AppIcon.appiconset"
)

# ─── Android mipmap sizes ───
# density -> scale factor
ANDROID_MIPMAPS = [
    ("mipmap-mdpi", 48),
    ("mipmap-hdpi", 72),
    ("mipmap-xhdpi", 96),
    ("mipmap-xxhdpi", 144),
    ("mipmap-xxxhdpi", 192),
]

ANDROID_RES_DIR = os.path.join(
    BASE_DIR, "android/app/src/main/res"
)

ANDROID_ICON_NAME = "ic_launcher.png"


def generate_ios_icons(logo_img):
    """Generate all iOS AppIcon sizes."""
    os.makedirs(IOS_OUTPUT_DIR, exist_ok=True)
    for filename, size in IOS_ICONS:
        icon = logo_img.resize((size, size), Image.LANCZOS)
        # Ensure RGBA for PNG output
        if icon.mode != "RGBA":
            icon = icon.convert("RGBA")
        icon.save(os.path.join(IOS_OUTPUT_DIR, filename), "PNG", optimize=True)
        print(f"  ✅ iOS: {filename} ({size}x{size})")


def generate_android_icons(logo_img):
    """Generate all Android mipmap sizes."""
    for density_dir, size in ANDROID_MIPMAPS:
        output_dir = os.path.join(ANDROID_RES_DIR, density_dir)
        os.makedirs(output_dir, exist_ok=True)
        icon = logo_img.resize((size, size), Image.LANCZOS)
        # Ensure RGBA for PNG output
        if icon.mode != "RGBA":
            icon = icon.convert("RGBA")
        icon.save(
            os.path.join(output_dir, ANDROID_ICON_NAME),
            "PNG",
            optimize=True,
        )
        print(f"  ✅ Android: {density_dir}/ic_launcher.png ({size}x{size})")


def main():
    print(f"📂 Source logo: {SOURCE_LOGO}")
    logo_img = Image.open(SOURCE_LOGO)
    
    # Convert to RGBA if needed for transparency support
    if logo_img.mode != "RGBA":
        logo_img = logo_img.convert("RGBA")
    
    print(f"📐 Original size: {logo_img.width}x{logo_img.height}")
    print()
    
    print("🍎 Generating iOS AppIcon sizes...")
    generate_ios_icons(logo_img)
    print()
    
    print("🤖 Generating Android mipmap sizes...")
    generate_android_icons(logo_img)
    print()
    
    print("🎉 All app icons generated successfully!")


if __name__ == "__main__":
    main()
