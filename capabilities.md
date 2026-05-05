# Capabilities Configuration

## Analysis

Based on operation guide analysis, SheetFix requires the following capabilities:

- File import (XLSX/CSV/TSV) via Files app, drag-and-drop, and Share Sheet
- Local-only data processing (no network)
- In-App Purchase (one-time $9.99 Pro unlock)
- No iCloud/sync requirements for MVP
- No push notifications
- No camera/photo library access
- No location services
- No HealthKit

## Auto-Configured Capabilities

| Capability | Status | Method |
|------------|--------|--------|
| In-App Purchase | ✅ Configured | Xcode capability + StoreKit 2 |

## Manual Configuration Required

| Capability | Status | Steps |
|------------|--------|-------|
| In-App Purchase Product | ⏳ Pending | 1. Open App Store Connect > In-App Purchases > Create product ID: com.zzoutuo.SheetFix.pro 2. Set price to $9.99 3. Set display name: "SheetFix Pro" 4. Set description: "Unlock unlimited cleaning and all features" |

## No Configuration Needed

- iCloud / CloudKit: Not needed for MVP (local-only storage)
- Push Notifications: Not needed
- HealthKit: Not applicable
- Camera / Photo Library: Not needed
- Location Services: Not needed
- Background Modes: Not needed
- Siri: Not needed
- Apple Watch: Not needed
- Sign in with Apple: Not needed

## File Type Support

| UTType | Extension | Import | Export |
|--------|-----------|--------|--------|
| com.microsoft.excel.xlsx | .xlsx | ✅ | ✅ |
| public.comma-separated-values-text | .csv | ✅ | ✅ |
| public.tab-separated-values-text | .tsv | ✅ | ✅ |

## Verification

- Build succeeded after configuration: ⏳ Pending
- All entitlements correct: ⏳ Pending
