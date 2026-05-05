# SheetFix - iOS Development Guide

## Executive Summary

SheetFix is a native iOS app that cleans messy spreadsheets in seconds. Targeted at B2B small business users who deal with vendor and customer Excel/CSV files, SheetFix detects and fixes duplicates, inconsistent date formats, extra spaces, non-standard column names, and currency mismatches — all offline, on-device, with zero data leaving the user's iPhone or iPad.

**Key Differentiators**:
- Only native iOS app dedicated to spreadsheet data cleaning (no competitor exists on App Store)
- 100% offline, privacy-first architecture — no cloud upload, no network calls
- One-time purchase of $9.99 vs. RowTidy's $15/month subscription
- One-tap "Fix All" workflow designed for non-technical business users
- Supports XLSX, CSV, and TSV import/export natively

**Target Audience**: Small business owners, operations staff, finance teams who regularly receive messy vendor spreadsheets and waste hours manually cleaning data before importing into ERP/CRM systems.

**Target Market**: United States (primary), global English-speaking markets

## Competitive Analysis

| App | Platform | Price | Strengths | Weaknesses | Our Advantage |
|-----|----------|-------|-----------|------------|---------------|
| **RowTidy** | Web | $15/month (Starter), $49/month (Pro) | AI-powered cleaning, schema mapping, batch processing | No mobile app, requires internet/upload, privacy risk (cloud), subscription fatigue | Native iOS, offline, one-time purchase, no data upload |
| **SheetCleaner** | Web (PWA) | Free / $20/month Pro | 9 dedup strategies, cross-sheet merge, 2M rows, local browser processing | No native iOS app, browser-dependent, complex UI | Native iOS, simpler workflow, one-tap fix, offline |
| **SheetCollector** | iOS | Free + IAP/Subscription | Multi-source import (CSV/XLSX/JSON/DB/images), PDF export, on-device | Data collector not cleaner, no auto-dedup/format standardization, subscription model | Purpose-built cleaning engine, one-tap fix, one-time purchase |
| **Easy CSV Editor** | iOS | Free + ~$5 IAP | Simple CSV editing on iOS | Manual editing only, no auto-cleaning, no dedup, no format standardization | Automated cleaning vs. manual editing |
| **Power Query** | Desktop (Excel) | Included with Office | Powerful, reusable queries | Too technical for small business, no mobile, steep learning curve | Simple one-tap workflow, no training needed |

## Apple Design Guidelines Compliance

- **HIG Navigation**: Tab-based navigation with clear hierarchy; Settings accessible from root
- **HIG Layout**: Adaptive layouts for iPhone and iPad using SwiftUI size classes; max-width constraint on iPad (720pt)
- **HIG Colors**: System colors for semantic meaning (red=critical, orange=warning, green=success, blue=primary action)
- **HIG Typography**: System font (SF Pro) with Dynamic Type support up to AX5
- **HIG Haptics**: UIImpactFeedbackGenerator for key actions (fix complete, issue detected)
- **HIG Privacy**: All data processed on-device; no network requests; Privacy Nutrition Label reflects zero data collection
- **HIG Accessibility**: VoiceOver labels on all interactive elements; Reduce Motion support; WCAG AA color contrast
- **HIG Dark Mode**: Full dark mode support using semantic colors

## Technical Architecture

- **Language**: Swift 5.9+
- **Framework**: SwiftUI (primary), SwiftData (persistence)
- **Data Parsing**: CoreXLSX (Apache 2.0) + SwiftCSV (MIT) via SPM
- **Data Processing**: Custom DataCleaningEngine (pure Swift, no dependencies)
- **Storage**: SwiftData for local persistence (cleaning history, user preferences)
- **Export**: CSV/TSV encoding (native), XLSX via CoreXLSX write
- **File Handling**: UniformTypeIdentifiers + FileManager + ShareLink
- **Concurrency**: async/await + Actor for file I/O and data processing
- **Testing**: XCTest + Swift Testing

## Module Structure

```
SheetFix/
├── SheetFixApp.swift
├── Models/
│   ├── SpreadsheetFile.swift
│   ├── DataIssue.swift
│   ├── ColumnInfo.swift
│   └── CleaningOptions.swift
├── Services/
│   ├── FileParserService.swift
│   ├── DataCleaningEngine.swift
│   ├── DataQualityAnalyzer.swift
│   └── ExportService.swift
├── ViewModels/
│   ├── ImportViewModel.swift
│   ├── QualityReportViewModel.swift
│   ├── CleaningViewModel.swift
│   └── ExportViewModel.swift
├── Views/
│   ├── Home/
│   │   ├── HomeView.swift
│   │   ├── ImportDropZone.swift
│   │   └── RecentFilesList.swift
│   ├── QualityReport/
│   │   ├── QualityReportView.swift
│   │   ├── QualityScoreRing.swift
│   │   └── IssueGroupView.swift
│   ├── Cleaning/
│   │   ├── CleaningProgressView.swift
│   │   ├── CleaningOptionsView.swift
│   │   └── CleaningResultView.swift
│   ├── Export/
│   │   ├── ExportView.swift
│   │   └── BeforeAfterPreview.swift
│   ├── Settings/
│   │   └── SettingsView.swift
│   └── Components/
│       ├── FileCard.swift
│       ├── SeverityBadge.swift
│       └── StatCard.swift
└── Resources/
    └── Assets.xcassets
```

## Implementation Flow

1. **Project Setup**: Configure SPM dependencies (CoreXLSX, SwiftCSV), set bundle ID to com.zzoutuo.SheetFix, deployment target iOS 17.0
2. **Data Models**: Create SwiftData models (SpreadsheetFile, DataIssue, ColumnInfo, CleaningOptions)
3. **File Parser Service**: Implement XLSX/CSV/TSV parsing with CoreXLSX and SwiftCSV; detect column types automatically
4. **Data Quality Analyzer**: Scan parsed data for issues (duplicates, date format inconsistencies, extra spaces, non-printable chars, column name variants, currency format mismatches, missing values)
5. **Data Cleaning Engine**: Implement cleaning functions (trimSpaces, removeNonPrintable, normalizeColumnNames, standardizeDates, standardizeCurrency, removeDuplicates, handleMissingValues)
6. **Home View**: File import via Files picker + drag-and-drop + Share Sheet; recent files list
7. **Quality Report View**: Quality score ring, issue groups by severity, fix-all and custom-fix CTAs
8. **Cleaning Progress View**: Step-by-step progress with animation
9. **Cleaning Result View**: Before/after statistics, quality score improvement, before/after data preview
10. **Export View**: Export to CSV/XLSX/TSV via ShareLink
11. **Settings View**: App preferences, policy page links, contact support, restore purchases
12. **IAP Integration**: StoreKit 2 for one-time purchase ($9.99 Pro unlock)
13. **Policy Pages**: Deploy support.html and privacy.html to GitHub Pages
14. **Testing**: Unit tests for DataCleaningEngine, FileParserService, ExportService

## UI/UX Design Specifications

- **Color Scheme**:
  - Primary: #007AFF (system blue — trust, professional)
  - Success: #34C759 (system green — cleaned, fixed)
  - Warning: #FF9500 (system orange — caution)
  - Critical: #FF3B30 (system red — severe issues)
  - Background: systemGroupedBackground
  - Card: secondarySystemGroupedBackground
- **Typography**: SF Pro (system), Dynamic Type support
- **Layout**: NavigationStack + List-based views; iPad max-width 720pt; ScrollView with .frame(maxWidth: .infinity)
- **Animations**: Spring animations for card expansion; progress animation for cleaning; confetti/checkmark for completion
- **Haptics**: .medium impact on issue detection; .heavy on fix completion; .success notification on export

## Code Generation Rules

- Architecture: MVVM + SwiftData; View → ViewModel → Service/Engine
- Dependency management: SPM only; minimize third-party dependencies
- Concurrency: async/await + Actor; all file I/O and data cleaning on background threads
- Error handling: Custom Error enums with user-friendly messages
- Privacy: All data processing on-device; zero network communication
- File size limit: MVP supports max 50,000 rows; show warning for larger files
- Memory: Stream processing for large files; avoid loading all data at once
- Naming: Swift API Design Guidelines; verb-first function names
- No comments in code; self-documenting via naming
- Free tier: 3 file cleanings per month, max 1,000 rows, no dedup/date/currency standardization
- Pro tier: Unlimited cleanings, 50,000 rows, all features; one-time $9.99 purchase

## Build & Deployment Checklist

- [ ] Bundle ID: com.zzoutuo.SheetFix
- [ ] Deployment Target: iOS 17.0
- [ ] SPM dependencies: CoreXLSX, SwiftCSV
- [ ] SwiftData models compiled
- [ ] Build succeeds on iPhone simulator
- [ ] Build succeeds on iPad simulator
- [ ] App icon generated and configured
- [ ] IAP product configured in StoreKit
- [ ] Policy pages deployed to GitHub Pages
- [ ] App Store metadata prepared (keytext.md)
- [ ] Screenshots captured for iPhone and iPad
- [ ] Push to GitHub repository
