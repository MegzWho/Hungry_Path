# HungryPath User Testing Guide

## Overview

This guide provides step-by-step instructions for evaluating the **HungryPath GPS Restaurant Locator** application as part of the thesis research. The evaluation follows ISO/IEC 25010 software quality standards.

---

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Installation](#installation)
3. [Testing Scenarios](#testing-scenarios)
4. [Metrics Collection](#metrics-collection)
5. [ISO/IEC 25010 Quality Survey](#isoiec-25010-quality-survey)
6. [Respondent Categories](#respondent-categories)
7. [Troubleshooting](#troubleshooting)
8. [Data Submission](#data-submission)

---

## Prerequisites

### Device Requirements

| Requirement | Minimum | Recommended |
|-------------|---------|-------------|
| **Android Version** | Android 8.0 (API 26) | Android 11+ (API 30+) |
| **iOS Version** | iOS 12.0 | iOS 15+ |
| **RAM** | 2 GB | 4 GB+ |
| **Storage** | 100 MB free | 500 MB free |
| **GPS** | Required | High-accuracy GPS |
| **Internet** | Required | Stable 4G/WiFi |

### Permissions Required

The app will request the following permissions:

- **Location** - Required for GPS-based restaurant discovery
- **Internet** - Required for map tiles and restaurant data

### Before You Begin

1. Ensure your device has a stable internet connection
2. Enable GPS/Location services on your device
3. Make sure you have sufficient battery (50%+ recommended)
4. Be in or near Santa Maria, Bulacan for accurate testing

---

## Installation

### Option A: Direct APK Installation (Android)

1. Download the APK file provided by the researcher
2. Open the APK file on your Android device
3. If prompted, allow installation from unknown sources
4. Complete the installation process
5. Open the HungryPath app

### Option B: TestFlight (iOS)

1. Install TestFlight from the App Store
2. Open the invitation link provided by the researcher
3. Accept the invitation and install HungryPath
4. Open the HungryPath app

### Option C: Development Build

```bash
cd hungry_path_flutter
flutter run --release
```

---

## Testing Scenarios

Complete each scenario and note your observations.

### Scenario 1: User Registration and Login

**Steps:**
1. Open the app
2. Tap "Create Account" or "Sign Up"
3. Enter your email address
4. Receive the 6-digit verification code via email
5. Enter the verification code
6. Complete the registration

**Expected Result:** Successfully logged in and redirected to home screen.

**Observations to Note:**
- Time taken to receive verification code
- Any error messages encountered
- Overall ease of the process

---

### Scenario 2: Browse Restaurants on Map

**Steps:**
1. From the home screen, tap "View Map"
2. Allow location permission if prompted
3. Observe the map loading with restaurant markers
4. Tap on different restaurant markers
5. View the restaurant preview card

**Expected Result:** Map displays with markers for nearby restaurants.

**Observations to Note:**
- Map loading time
- Accuracy of your current location (blue dot)
- Responsiveness when tapping markers
- Clarity of restaurant information in preview

---

### Scenario 3: Search for Restaurants

**Steps:**
1. Go to the Restaurant List screen
2. Use the search bar to search for a restaurant by name
3. Search for "Jollibee" or any restaurant you know
4. Observe the search results

**Expected Result:** Relevant restaurants appear in search results.

**Observations to Note:**
- Speed of search results
- Relevance of results to your query
- Handling of partial/misspelled searches

---

### Scenario 4: Filter Restaurants

**Steps:**
1. Go to the Restaurant List screen
2. Tap the filter icon
3. Filter by cuisine type (e.g., "Filipino")
4. Filter by distance (e.g., "1 km")
5. Toggle "Open Now" filter
6. Observe filtered results

**Expected Result:** Restaurant list updates based on applied filters.

**Observations to Note:**
- Speed of filter application
- Accuracy of distance calculations
- Accuracy of "Open Now" status
- Ease of applying/removing filters

---

### Scenario 5: View Restaurant Details

**Steps:**
1. Select any restaurant from the list
2. View the restaurant detail screen
3. Check the following information:
   - Restaurant name and address
   - Operating hours
   - Cuisine type
   - Available services (Dine-in, Takeout, Delivery)
   - Photo gallery
4. Scroll through the photos

**Expected Result:** Complete restaurant information displayed.

**Observations to Note:**
- Completeness of information
- Photo loading speed
- Layout and readability

---

### Scenario 6: Navigate to Restaurant

**Steps:**
1. From a restaurant detail screen, tap "Get Directions"
2. Choose your preferred navigation app (Google Maps, Waze)
3. Observe if the correct destination is set

**Expected Result:** External navigation app opens with correct restaurant location.

**Observations to Note:**
- Correct destination coordinates
- Smooth handoff to navigation app
- Time to launch external app

---

### Scenario 7: Manage Favorites

**Steps:**
1. View any restaurant detail
2. Tap the heart/favorite icon to add to favorites
3. Go to the Favorites screen
4. Verify the restaurant appears in your favorites
5. Remove the restaurant from favorites
6. Verify it's removed from the list

**Expected Result:** Favorites are saved and can be managed.

**Observations to Note:**
- Speed of adding/removing favorites
- Persistence of favorites (close and reopen app)
- Visual feedback when favoriting

---

### Scenario 8: View Reviews (if available)

**Steps:**
1. From a restaurant detail screen, tap "Reviews"
2. View existing reviews
3. Read review content and ratings

**Expected Result:** Reviews are displayed if available.

**Observations to Note:**
- Review loading speed
- Clarity of review display
- Helpful rating information

---

## Metrics Collection

The app automatically collects anonymous performance metrics for thesis evaluation.

### Accessing Metrics Dashboard

1. From the home screen, go to **Settings** or **Admin**
2. Tap **"Metrics Dashboard"**
3. View collected metrics

### Available Metrics

| Metric | Description |
|--------|-------------|
| **App Start Time** | Time from launch to home screen |
| **Map Load Time** | Time to fully render map with markers |
| **Search Response Time** | Time from search query to results |
| **Screen Load Times** | Time to load each major screen |
| **Filter Response Time** | Time to apply filters |

### Exporting Metrics Data

1. Open Metrics Dashboard
2. Review collected data
3. Tap **"Export CSV"**
4. Share the CSV file with the researcher

**Important:** Metrics are stored locally and do not contain personal information.

---

## ISO/IEC 25010 Quality Survey

The quality survey evaluates the app against international software quality standards.

### Accessing the Survey

1. From the home screen, go to **Settings**
2. Tap **"Quality Survey"** or navigate to `/survey`
3. Complete all questions honestly

### Survey Structure

The survey covers 6 quality characteristics with 21 questions total:

| Category | Questions | Description |
|----------|-----------|-------------|
| **Functional Suitability** | 4 | Accuracy and completeness of features |
| **Performance Efficiency** | 4 | Speed and responsiveness |
| **Compatibility** | 3 | Device and platform compatibility |
| **Usability** | 4 | Ease of use and learnability |
| **Reliability** | 3 | Stability and error handling |
| **Security** | 3 | Data protection and privacy |

### Rating Scale (Likert Scale)

| Score | Meaning |
|-------|---------|
| **5** | Strongly Agree |
| **4** | Agree |
| **3** | Neutral |
| **2** | Disagree |
| **1** | Strongly Disagree |

### Score Interpretation

| Weighted Mean | Interpretation |
|---------------|----------------|
| 4.21 - 5.00 | Highly Acceptable |
| 3.41 - 4.20 | Acceptable |
| 2.61 - 3.40 | Moderately Acceptable |
| 1.81 - 2.60 | Slightly Acceptable |
| 1.00 - 1.80 | Not Acceptable |

### Completing the Survey

1. Select your respondent type (IT Expert or End User)
2. Answer ALL 21 questions
3. Review your responses
4. Tap **"Submit Survey"**
5. Export survey results as CSV if prompted

---

## Respondent Categories

### IT Expert

You qualify as an **IT Expert** if you meet ANY of the following:

- Computer Science/IT degree or currently pursuing one
- 2+ years of software development experience
- Professional experience in mobile app development
- Technical role in IT industry (developer, QA, system admin, etc.)
- Academic background in software engineering

**IT Expert Focus Areas:**
- Technical implementation quality
- Code architecture implications
- Performance optimization
- Security best practices
- Scalability considerations

### End User

You qualify as an **End User** if:

- You are a general smartphone user
- You would use this app to find restaurants
- You don't have technical IT/development background
- You are a resident or visitor of Santa Maria, Bulacan

**End User Focus Areas:**
- Ease of use
- Intuitive navigation
- Visual appeal
- Practical usefulness
- Real-world applicability

---

## Troubleshooting

### Common Issues and Solutions

#### App Won't Start

- **Solution:** Ensure your device meets minimum requirements
- **Solution:** Try reinstalling the app
- **Solution:** Restart your device

#### Location Not Working

- **Solution:** Enable GPS in device settings
- **Solution:** Grant location permission to the app
- **Solution:** Ensure you're outdoors or near a window
- **Solution:** Try toggling airplane mode on/off

#### Map Not Loading

- **Solution:** Check internet connection
- **Solution:** Wait a few seconds for tiles to load
- **Solution:** Pull down to refresh the map

#### Slow Performance

- **Solution:** Close other apps running in background
- **Solution:** Ensure sufficient storage space
- **Solution:** Try with WiFi instead of mobile data

#### Login Issues

- **Solution:** Check email spam folder for verification code
- **Solution:** Request a new verification code
- **Solution:** Ensure email is correctly typed

#### Restaurants Not Appearing

- **Solution:** Check your location is in Santa Maria, Bulacan
- **Solution:** Clear filters if applied
- **Solution:** Pull down to refresh restaurant list

### Reporting Issues

If you encounter issues not listed above:

1. Note the exact steps that caused the issue
2. Take a screenshot if possible
3. Note your device model and OS version
4. Report to the researcher with all details

---

## Data Submission

After completing all testing scenarios:

### Step 1: Export Metrics

1. Open Metrics Dashboard
2. Tap "Export CSV"
3. Save or share the file

### Step 2: Complete Survey

1. Navigate to Quality Survey
2. Complete all 21 questions
3. Submit and export results

### Step 3: Submit to Researcher

Send the following to the researcher:

1. **Metrics CSV file** - Performance data
2. **Survey CSV file** - Quality evaluation responses
3. **Testing notes** - Any observations or issues encountered
4. **Device information** - Model and OS version

### Contact

For questions or issues during testing, contact the researcher:

- **Project:** HungryPath GPS Restaurant Locator
- **Institution:** [Your Institution]
- **Thesis Adviser:** [Adviser Name]

---

## Thank You

Thank you for participating in this thesis evaluation. Your feedback is invaluable in assessing the quality of the HungryPath application and contributing to the research on GPS-based restaurant locator systems.

Your responses will be used solely for academic purposes and will remain anonymous.

---

*Document Version: 1.0*  
*Last Updated: January 2026*
