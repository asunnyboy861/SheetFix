# SheetFix - NowGit Deployment Guide

## Repository Information

- **Repository Name**: SheetFix
- **Bundle ID**: com.zzoutuo.SheetFix
- **GitHub Owner**: asunnyboy861
- **Primary Branch**: main
- **Repository URL**: https://github.com/asunnyboy861/SheetFix

## GitHub Pages Configuration

- **Deployment Source**: main branch / docs folder
- **Custom Domain**: None (using github.io default)
- **HTTPS**: Enabled (default)
- **Site URL**: https://asunnyboy861.github.io/SheetFix/

## Policy Pages

### Privacy Policy
- **Path**: docs/privacy.html
- **URL**: https://asunnyboy861.github.io/SheetFix/privacy.html
- **Status**: ✅ Required for App Store submission

### Support Page
- **Path**: docs/support.html
- **URL**: https://asunnyboy861.github.io/SheetFix/support.html
- **Status**: ✅ Required for App Store submission

### Terms of Use
- **Status**: ❌ Not required (one-time purchase, not subscription)

## App Store Connect Links

The following URLs must be configured in App Store Connect:

| Field | URL |
|-------|-----|
| Privacy Policy URL | https://asunnyboy861.github.io/SheetFix/privacy.html |
| Support URL | https://asunnyboy861.github.io/SheetFix/support.html |

## Deployment Steps

1. Push code to GitHub repository
2. Create `docs/` folder with policy HTML pages
3. Enable GitHub Pages in repository Settings > Pages
4. Set source to `main` branch `/docs` folder
5. Verify pages are accessible at the URLs above
6. Update App Store Connect with the policy URLs

## Build & Version Info

- **Version**: 1.0.0
- **Build**: 1
- **Minimum iOS**: 17.0
- **Device**: iPhone & iPad
- **Architecture**: arm64

## File Structure

```
SheetFix/
├── .github/
├── docs/
│   ├── privacy.html
│   └── support.html
├── SheetFix/
│   ├── SheetFix/
│   │   ├── Models/
│   │   ├── Services/
│   │   ├── ViewModels/
│   │   ├── Views/
│   │   ├── Assets.xcassets/
│   │   ├── ContentView.swift
│   │   └── SheetFixApp.swift
│   └── SheetFix.xcodeproj/
├── capabilities.md
├── icon.md
├── nowgit.md
├── price.md
├── us.md
└── .gitignore
```

## CI/CD

- **GitHub Actions**: Not configured for MVP
- **Manual Build**: Xcode > Archive > Distribute App
- **TestFlight**: Manual upload via Xcode

## Release Checklist

- [ ] Code compiles without errors
- [ ] All features implemented per us.md
- [ ] Privacy Policy page deployed and accessible
- [ ] Support page deployed and accessible
- [ ] App Store Connect metadata filled in
- [ ] Screenshots captured for all required device sizes
- [ ] IAP product configured in App Store Connect
- [ ] Archive built and uploaded to App Store Connect
- [ ] TestFlight beta testing completed
- [ ] App Store review submitted
