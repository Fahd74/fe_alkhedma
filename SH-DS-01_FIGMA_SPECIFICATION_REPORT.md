# Task SH-DS-01 — Figma Design System Specification Report

**Status:** VERIFIED — Ready for Implementation Review  
**Date:** 2024  
**Task:** Design System implementation from completed Figma  
**Human Owner:** Alaa  
**Figma File:** `Sodo0v1LRx38E9b7aJMl0o` (Untitled)  
**Design System Page:** Node `1:2`

---

## EXECUTIVE SUMMARY

✅ **Figma Connection:** Successfully established and verified  
✅ **Design Tokens Extracted:** All colors, typography, spacing, and radii extracted from live Figma  
✅ **Components Analyzed:** 6 major component groups with all variants documented  
✅ **Missing Specifications:** Identified and documented (SVG assets, some effects)  

This report separates **verified Figma values** from **items requiring clarification** or **Flutter-specific implementation decisions**.

---

## 1. VERIFIED DESIGN TOKENS (EXTRACTED FROM FIGMA)

### 1.1 COLOR PALETTE

#### Brand Colors
| Token Name | Hex Value | Usage | Source |
|------------|-----------|-------|--------|
| `--color/brand/primary` | `#F17E07` | Primary brand orange, buttons, focus states | ✅ Verified |

#### Text Colors
| Token Name | Value | Usage | Source |
|------------|-------|-------|--------|
| `--color/text/primary` | `#1C1C1C` | Main text color | ✅ Verified |
| `--color/text/secondary` | `rgba(28,28,28,0.6)` | Secondary/hint text, 60% opacity | ✅ Verified |
| `--color/text/on-brand` | `white` | Text on brand background | ✅ Verified |

#### Background Colors
| Token Name | Value | Usage | Source |
|------------|-------|-------|--------|
| `--color/bg/screen` | `#FDFDFD` | Screen background | ✅ Verified |
| `--color/bg/surface` | `white` | Card/surface background | ✅ Verified |

#### Border Colors
| Token Name | Value | Usage | Source |
|------------|-------|-------|--------|
| `--color/border/default` | `#E5E5E5` | Default border | ✅ Verified |
| `--color/border/brand-soft` | `rgba(241,126,7,0.5)` | Soft brand border (50% opacity) | ✅ Verified |

#### Status Colors
| Token Name | Value | Usage | Source |
|------------|-------|-------|--------|
| `--color/status/danger` | `#E5484D` | Error, reject, cancel | ✅ Verified |

#### State Colors
| Token Name | Value | Usage | Source |
|------------|-------|-------|--------|
| `--color/state/disabled-brand` | `rgba(241,126,7,0.4)` | Disabled primary buttons (40% opacity) | ✅ Verified |
| `--color/state/disabled-danger` | `rgba(229,72,77,0.4)` | Disabled danger buttons (40% opacity) | ✅ Verified |

#### Status Tint Colors (14% opacity backgrounds for status chips)
| Token Name | Value | Status | Source |
|------------|-------|--------|--------|
| `--color/tint/warning` | `rgba(255,178,0,0.14)` | Pending | ✅ Verified |
| `--color/tint/info` | `rgba(0,132,255,0.14)` | Accepted | ✅ Verified |
| `--color/tint/brand` | `rgba(241,126,7,0.14)` | OnTheWay | ✅ Verified |
| `--color/tint/progress` | `rgba(13,52,84,0.14)` | InProgress | ✅ Verified |
| `--color/tint/success` | `rgba(47,163,107,0.14)` | Completed | ✅ Verified |
| `--color/tint/danger` | `rgba(229,72,77,0.14)` | Rejected | ✅ Verified |
| `--color/tint/neutral` | `rgba(28,28,28,0.14)` | Cancelled, Expired | ✅ Verified |

#### Glass/Translucent Effects
| Token Name | Value | Usage | Source |
|------------|-------|-------|--------|
| `--color/glass/input-fill` | `rgba(255,255,255,0.1)` | Input field background (10% white) | ✅ Verified |
| `--color/glass/bar-fill` | `rgba(241,126,7,0.18)` | Tab bar background (18% brand) | ✅ Verified |
| `--color/glass/stroke-light` | `rgba(255,255,255,0.7)` | Tab bar border (70% white) | ✅ Verified |
| `--color/glass/active-tab` | `rgba(255,255,255,0.9)` | Active tab background (90% white) | ✅ Verified |

---

### 1.2 TYPOGRAPHY

**Primary Font Family:** `Cairo` (Arabic font)  
**Secondary Font Family:** `Poppins` (Latin numerals for prices)

#### Text Styles

| Style Name | Font | Weight | Size | Line Height | Letter Spacing | Usage | Source |
|------------|------|--------|------|-------------|----------------|-------|--------|
| **Button/Label** | Cairo | 700 (Bold) | 16px | 24px | 0 | Button text | ✅ Verified |
| **Heading/Section** | Cairo | 600 (SemiBold) | 17px | 26px | 0 | Section headings, card titles | ✅ Verified |
| **Body/Small** | Cairo | 500 (Medium) | 13px | 20px | 0 | Small body text, tabs, status chips | ✅ Verified |
| **Input/Label & Value** | Cairo | 500 (Medium) | 14px | 22px | 0 | Input labels and values | ✅ Verified |
| **Caption/Regular** | Cairo | 400 (Regular) | 12px | 18px | 0 | Timestamps, captions, hints | ✅ Verified |
| **Number/Price** | Poppins | 600 (SemiBold) | 17px | 24px | 0 | Small price displays (negotiation) | ✅ Verified |
| **Number/Price Large** | Poppins | 600 (SemiBold) | 28px | 36px | 0 | Large price displays (quote cards) | ✅ Verified |

**Cairo Font Weights Needed:**
- 400 (Regular)
- 500 (Medium)
- 600 (SemiBold)
- 700 (Bold)

**Poppins Font Weights Needed:**
- 600 (SemiBold)

---

### 1.3 SPACING

| Token Name | Value (px) | Usage | Source |
|------------|------------|-------|--------|
| `--spacing/xs` | 4px | Extra small gaps (tab items, chip gaps) | ✅ Verified |
| `--spacing/sm` | 8px | Small gaps (tab bar padding, chip content) | ✅ Verified |
| `--spacing/md` | 12px | Medium gaps/padding (cards, buttons vertical) | ✅ Verified |
| `--spacing/lg` | 16px | Large padding (cards, negotiation items) | ✅ Verified |
| `--spacing/2xl` | 24px | Button horizontal padding | ✅ Verified |

**Base scale:** 4px increment system

---

### 1.4 BORDER RADIUS

| Token Name | Value | Usage | Source |
|------------|-------|-------|--------|
| `--radius/md` | 15px | Input fields, tabs, negotiation items | ✅ Verified |
| `--radius/lg` | 20px | Cards, tab bar | ✅ Verified |
| `--radius/full` | 100px | Buttons, status chips (fully rounded) | ✅ Verified |

---

### 1.5 COMPONENT DIMENSIONS

| Component | Dimension | Value | Source |
|-----------|-----------|-------|--------|
| Button | Height | 52px | ✅ Verified |
| Button | Width | 343px (mobile default) | ✅ Verified |
| Button | Horizontal Padding | 24px | ✅ Verified |
| Button | Vertical Padding | 12px | ✅ Verified |
| Input Field | Height | 56px | ✅ Verified |
| Input Field | Width | 382px (mobile default) | ✅ Verified |
| Input Field | Horizontal Padding | 15px | ✅ Verified |
| Input Label Cut | Horizontal Padding | 6px | ✅ Verified |
| Status Chip | Dot Size | 8×8px | ✅ Verified |
| Status Chip | Horizontal Padding | 12px | ✅ Verified |
| Status Chip | Vertical Padding | 4px | ✅ Verified |
| Status Chip | Gap | 8px | ✅ Verified |
| Tab Bar | Height | 74px | ✅ Verified |
| Tab Bar | Width | 358px | ✅ Verified |
| Tab Bar | Padding | 8px | ✅ Verified |
| Tab Icon | Size | 28×28px | ✅ Verified |
| Tab Item | Height | 56px | ✅ Verified |
| Quote Card | Width | 343px | ✅ Verified |
| Quote Card | Padding | 16px | ✅ Verified |
| Negotiation Item | Width | 343px | ✅ Verified |
| Negotiation Item | Padding | 16px | ✅ Verified |
| Negotiation Item | Gap | 16px | ✅ Verified |

---

### 1.6 EFFECTS

| Effect Name | Type | Value | Usage | Source |
|-------------|------|-------|-------|--------|
| Glass/Input | GLASS | Blur radius: 4px | Input field background | ✅ Verified |
| Glass/Surface | GLASS | Blur radius: 8px | Tab bar, glass surfaces | ✅ Verified |

**Note:** Flutter implementation uses `BackdropFilter` with `ImageFilter.blur` for glass/frosted effects.

---

## 2. COMPONENTS SPECIFICATION

### 2.1 BUTTON COMPONENT

**Node ID:** `1:59`  
**Figma Description:** "Primary = main action (one per screen). Secondary = supporting action. Danger = reject / cancel. Width fills container on screens."

#### Variants

| Style | State | Background | Border | Text Color | Opacity | Source |
|-------|-------|------------|--------|------------|---------|--------|
| **Primary** | Default | `#F17E07` | None | `white` | 100% | ✅ Verified |
| **Primary** | Disabled | `rgba(241,126,7,0.4)` | None | `white` | 100% | ✅ Verified |
| **Secondary** | Default | `white` | 1.5px `#F17E07` | `#1C1C1C` | 100% | ✅ Verified |
| **Secondary** | Disabled | `white` | 1.5px `rgba(241,126,7,0.4)` | `#1C1C1C` | 50% (text) | ✅ Verified |
| **Danger** | Default | transparent | 1.5px `#E5484D` | `#E5484D` | 100% | ✅ Verified |
| **Danger** | Disabled | transparent | 1.5px `rgba(229,72,77,0.4)` | `#E5484D` | 50% (text) | ✅ Verified |

#### Specifications
- **Height:** 52px
- **Border Radius:** Full (100px)
- **Padding:** 24px horizontal, 12px vertical
- **Text:** Cairo Bold, 16px, 24px line height
- **Default Width:** 343px (should expand to fill container on screens)
- **Default Label:** "تأكيد"

#### Usage Rules
- **Primary:** One per screen, main CTA
- **Secondary:** Supporting actions
- **Danger:** Reject/cancel actions

---

### 2.2 INPUT FIELD COMPONENT

**Node ID:** `111:51`  
**Figma Description (Arabic):** "حقل إدخال بعنوان طافي يقطع البوردر + تأثير Glass" (Input field with floating label that cuts the border + Glass effect)

#### Variants

| State | Border | Label Color | Label Position | Glass Effect | Source |
|-------|--------|-------------|----------------|--------------|--------|
| **Default** | 1px `#F17E07` | `rgba(28,28,28,0.6)` | Floating (top -12px) | Yes | ✅ Verified |
| **Filled** | 1px `#F17E07` | `rgba(28,28,28,0.6)` | Floating (top -12px) | Yes | ✅ Verified |
| **Focus** | 2px `#F17E07` | `#F17E07` | Floating (top -13px) | Yes | ✅ Verified |
| **Error** | 1px `#E5484D` | `#E5484D` | Floating (top -12px) | Yes | ✅ Verified |

#### Specifications
- **Height:** 56px
- **Width:** 382px (mobile default)
- **Border Radius:** 15px
- **Padding:** 15px horizontal
- **Text:** Cairo Medium, 14px, 22px line height
- **Label Cut Padding:** 6px horizontal
- **Label Background:** `#FDFDFD` (screen background — cuts through border)
- **Input Background:** `rgba(255,255,255,0.1)` (10% white glass)
- **Glass Blur:** 4px
- **Default Label:** "الاسم الكامل"

#### Key Features
1. **Floating Label:** Label positioned at top -12px, cuts through border
2. **Label Background:** Uses screen background color to create "cut" effect
3. **Glass Effect:** 10% white background with 4px blur
4. **Focus State:** Thicker border (2px vs 1px), label turns primary color
5. **Error State:** Border and label turn red
6. **RTL:** Text direction right-to-left, label positioned on right

---

### 2.3 STATUS CHIP COMPONENT

**Node ID:** `1:72`  
**Figma Description:** "Booking status per SRS Appendix C: Pending, Accepted, On The Way, In Progress, Completed, Rejected, Cancelled, Expired."

#### All Status Variants

| Status | Background | Text | Dot Color | Arabic Label | Source |
|--------|------------|------|-----------|--------------|--------|
| **Pending** | `rgba(255,178,0,0.14)` | `#1C1C1C` | Yellow | "قيد المراجعة" | ✅ Verified |
| **Accepted** | `rgba(0,132,255,0.14)` | `#1C1C1C` | Blue | "مقبول" | ✅ Verified |
| **OnTheWay** | `rgba(241,126,7,0.14)` | `#1C1C1C` | Orange | "في الطريق" | ✅ Verified |
| **InProgress** | `rgba(13,52,84,0.14)` | `#1C1C1C` | Dark Blue | "جاري التنفيذ" | ✅ Verified |
| **Completed** | `rgba(47,163,107,0.14)` | `#1C1C1C` | Green | "مكتمل" | ✅ Verified |
| **Rejected** | `rgba(229,72,77,0.14)` | `#1C1C1C` | Red | "مرفوض" | ✅ Verified |
| **Cancelled** | `rgba(28,28,28,0.14)` | `#1C1C1C` | Gray | "ملغي" | ✅ Verified |
| **Expired** | `rgba(28,28,28,0.14)` | `#1C1C1C` | Gray | "منتهي" | ✅ Verified |

#### Specifications
- **Border Radius:** Full (100px)
- **Padding:** 12px horizontal, 4px vertical
- **Gap:** 8px between text and dot
- **Text:** Cairo Medium, 13px, 20px line height
- **Dot Size:** 8×8px
- **Dot:** SVG icon (requires download from Figma)

#### Notes
- **Cancelled and Expired share the same gray tint**
- **Each status has a unique colored dot SVG**
- **Text is always primary black (`#1C1C1C`)**

---

### 2.4 QUOTE CARD COMPONENT

**Node ID:** `1:114`  
**Figma Description:** "Custom Quote / Counteroffer card (FR-PRICE-001..012). Floor note reflects the EGP 300 platform minimum; per-service minimum shown from provider data."

#### Variants
- **Type=Quote:** Customer's initial offer or counteroffer
- **Type=Counteroffer:** Provider's counteroffer

#### Specifications
- **Width:** 343px
- **Background:** `white`
- **Border:** 1px `#E5E5E5`
- **Border Radius:** 20px
- **Padding:** 16px
- **Gap:** 12px between sections

#### Content Structure
1. **Header Row:**
   - **Timestamp:** Cairo Regular, 12px (secondary color) — Right-aligned
   - **Title:** Cairo SemiBold, 17px, 26px line height — Left-aligned
   - Text: "عرض سعر" (Quote) or "عرض مقابل" (Counteroffer)

2. **Price Display:**
   - **Font:** Poppins SemiBold, 28px, 36px line height
   - **Color:** `#F17E07` (brand primary)
   - **Format:** "EGP 450"
   - **Alignment:** Right

3. **Floor Note:**
   - **Text:** Cairo Regular, 12px, secondary color
   - **Content:** "الحد الأدنى للعرض 300 جنيه"

4. **Description:**
   - **Text:** Cairo Medium, 13px, 20px line height
   - **Color:** Primary text
   - **Example:** "التكلفة تشمل قطع الغيار والعمالة حسب وصف المشكلة."

5. **Action Buttons:**
   - **Layout:** Horizontal row, 8px gap
   - **Left Button:** Primary (e.g., "قبول العرض")
   - **Right Button:** Secondary (e.g., "تفاوض")
   - **Buttons expand equally** (flex: 1)

---

### 2.5 TAB BAR COMPONENT

**Node ID:** `1:135`  
**Figma Description:** "Floating glass tab bar. Customer: Home / Bookings / Chats / Profile. Provider: Home / Requests / Calendar / Profile. Icons reuse the originals from the existing nav."

#### Role-Based Tabs

**Customer Tabs:**
1. الرئيسية (Home)
2. حجوزاتي (Bookings)
3. محادثاتي (Chats)
4. حسابي (Profile)

**Provider Tabs:**
1. الرئيسية (Home)
2. الطلبات (Requests)
3. المواعيد (Calendar)
4. حسابي (Profile)

#### Specifications
- **Width:** 358px
- **Height:** 74px
- **Background:** `rgba(241,126,7,0.18)` (18% brand with glass)
- **Border:** 1px `rgba(255,255,255,0.7)` (70% white)
- **Border Radius:** 20px
- **Padding:** 8px
- **Tab Gap:** 4px
- **Glass Blur:** 8px

#### Tab Item
- **Height:** 56px
- **Border Radius:** 15px
- **Padding:** 4px vertical
- **Layout:** Vertical (icon + label)
- **Gap:** 4px
- **Flex:** 1 (equal width distribution)

#### Tab States
| State | Background | Text Weight | Text Color | Source |
|-------|------------|-------------|------------|--------|
| **Active** | `rgba(255,255,255,0.9)` | Bold (700) | `#1C1C1C` | ✅ Verified |
| **Inactive** | transparent | Medium (500) | `rgba(28,28,28,0.6)` | ✅ Verified |

#### Tab Content
- **Icon:** 28×28px SVG (requires download from Figma)
- **Label:** Cairo Medium/Bold, 13px, 20px line height

---

### 2.6 NEGOTIATION ITEM COMPONENT

**Node ID:** `1:292`  
**Figma Description:** "One row of quote history (FR-PRICE-007): sender, amount, reason, timestamp."

#### Variants
- **Sender=Provider:** Default border (`#E5E5E5`)
- **Sender=Customer:** Brand-soft border (`rgba(241,126,7,0.5)`)

#### Specifications
- **Width:** 343px
- **Background:** `white`
- **Border Radius:** 15px
- **Padding:** 16px
- **Gap:** 16px (between price and details)

#### Layout
**Horizontal Row:**
1. **Price** (left):
   - Font: Poppins SemiBold, 17px, 24px line height
   - Color: `#1C1C1C`
   - Format: "EGP 500"

2. **Details Column** (right, flex: 1):
   - **Sender Name:**
     - Font: Cairo Bold, 13px, 20px line height
     - Text: "أنت" (You/Customer) or "مقدم الخدمة" (Provider)
   - **Reason:**
     - Font: Cairo Regular, 12px, 18px line height
     - Color: `rgba(28,28,28,0.6)`
   - **Timestamp:**
     - Font: Cairo Regular, 12px, 18px line height
     - Color: `rgba(28,28,28,0.6)`
     - Format: "أمس 4:10 م"

#### Border Logic
- **Provider message:** Neutral gray border
- **Customer message:** Soft brand border (highlights user's own offers)

---

## 3. MISSING / REQUIRES DOWNLOAD

### 3.1 SVG Assets (Temporary URLs — Must Download)

All SVG icons are available as **temporary 7-day URLs** from Figma. These must be downloaded and stored in the project.

#### Status Chip Dots (8×8px colored SVGs)
- ⚠️ Pending dot (yellow)
- ⚠️ Accepted dot (blue)
- ⚠️ OnTheWay dot (orange)
- ⚠️ InProgress dot (dark blue)
- ⚠️ Completed dot (green)
- ⚠️ Rejected dot (red)
- ⚠️ Cancelled/Expired dot (gray)

#### Tab Bar Icons (28×28px)
- ⚠️ Home icon
- ⚠️ Bookings/Requests icon
- ⚠️ Chats/Calendar icon
- ⚠️ Profile icon

**Action Required:** Download all SVGs from temporary Figma URLs and store in `assets/icons/`

---

### 3.2 Additional Components NOT on Design System Page

The following may exist on other Figma pages (auth, client) but were not extracted:

- ⚠️ Loading states / spinners
- ⚠️ Empty state illustrations/messages
- ⚠️ Error state illustrations/messages
- ⚠️ Dialog/modal layouts
- ⚠️ Toast/snackbar notifications
- ⚠️ App bar / navigation bar
- ⚠️ Form validation messages
- ⚠️ Image upload placeholders
- ⚠️ Chat message bubbles
- ⚠️ Provider cards
- ⚠️ Booking cards

**Decision Required:** Should we extract these from `auth` (1:310) and `client` (1:1103) pages, or implement generic versions?

---

### 3.3 Shadows / Elevations

**Status:** ⚠️ NOT EXPLICITLY DEFINED in extracted Figma data

Cards and surfaces appear flat with borders. No elevation shadows were detected in the extracted CSS.

**Decision Required:** 
- Use Material Design elevation system?
- Keep flat design with borders only?
- Extract from actual Figma layers?

---

### 3.4 Animations / Transitions

**Status:** ⚠️ NOT DEFINED

The following transition behaviors are Flutter implementation decisions:

- Button press states
- Input focus animations
- Tab switching transitions
- Card hover/press (if applicable)
- Loading spinner animation
- Dialog open/close
- Snackbar slide-in

**Decision Required:** Should we follow Material Design motion guidelines or extract from Figma prototypes?

---

### 3.5 Accessibility Labels

**Status:** ⚠️ PARTIALLY DEFINED

The following require explicit semantic labels:

- Icon-only buttons (tab bar icons, icon buttons)
- Status chip dot icons
- Input field hints
- Error messages
- Loading states

**Decision Required:** Should Arabic semantic labels be provided, or should we implement i18n?

---

## 4. FLUTTER-SPECIFIC IMPLEMENTATION DECISIONS

### 4.1 Glass Effect Implementation

**Figma Effect:** `GLASS` with blur radius 4px or 8px  
**Flutter Implementation:**
```dart
BackdropFilter(
  filter: ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0), // or 8.0
  child: Container(
    color: Colors.white.withOpacity(0.1), // or specific RGBA
  ),
)
```

**Note:** BackdropFilter requires a parent with content to blur. May need adjustment based on actual screen backgrounds.

---

### 4.2 Floating Label "Cut" Effect

**Figma Technique:** Label has screen background color (`#FDFDFD`) to visually "cut" the border

**Flutter Implementation Options:**
1. **Stack with Positioned:** Label with background color positioned on border
2. **InputDecoration.labelStyle with filled background**
3. **Custom painter for border with gap**

**Recommended:** Use Stack approach for precise control matching Figma.

---

### 4.3 Font Integration

**Cairo Font:**
- Must be added via `google_fonts` package OR
- Downloaded and added to `pubspec.yaml` assets

**Poppins Font:**
- Required only for price numerals
- Can use `google_fonts` or local assets

**Decision Required:** 
- Use `google_fonts` package (requires internet on first load, then cached)?
- Download fonts and bundle with app (larger APK)?

---

### 4.4 RTL Support

**Figma Direction:** All text is RTL, components are right-aligned

**Flutter Implementation:**
```dart
MaterialApp(
  locale: Locale('ar', 'EG'),
  supportedLocales: [Locale('ar', 'EG')],
  localizationsDelegates: [...],
  builder: (context, child) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: child!,
    );
  },
)
```

**Widget-level:** Use `Directionality` and directional properties (`start`/`end` instead of `left`/`right`)

---

### 4.5 Component State Management

**States Required:**
- Button: `enabled`, `disabled`, `pressed` (optional)
- Input: `default`, `filled`, `focused`, `error`
- Tab: `active`, `inactive`
- Status Chip: static (no states)

**Flutter Implementation:**
- Use `StatefulWidget` for interactive components
- Use `setState()` or state management (Bloc/Cubit as per project requirement)
- Material `InkWell` / `GestureDetector` for touch feedback

---

## 5. IMPLEMENTATION STRUCTURE PROPOSAL

### 5.1 Folder Organization

```
lib/
├── core/
│   ├── theme/
│   │   ├── app_theme.dart              # Main ThemeData
│   │   └── theme_extensions.dart       # Custom theme extensions
│   └── tokens/
│       ├── app_colors.dart             # All color tokens
│       ├── app_typography.dart         # Text styles
│       ├── app_spacing.dart            # Spacing constants
│       ├── app_radius.dart             # Border radius values
│       └── app_dimensions.dart         # Component dimensions
├── shared/
│   └── widgets/
│       ├── buttons/
│       │   ├── app_primary_button.dart
│       │   ├── app_secondary_button.dart
│       │   └── app_danger_button.dart
│       ├── fields/
│       │   ├── app_text_field.dart
│       │   └── app_password_field.dart
│       ├── cards/
│       │   ├── app_card.dart
│       │   ├── quote_card.dart
│       │   └── negotiation_item.dart
│       ├── chips/
│       │   └── status_chip.dart
│       ├── navigation/
│       │   └── app_tab_bar.dart
│       └── states/
│           ├── loading_widget.dart     # (To be designed)
│           ├── empty_state_widget.dart # (To be designed)
│           └── error_widget.dart       # (To be designed)
├── demo/
│   └── design_system_demo_screen.dart  # Component gallery
└── main.dart                            # Apply theme, RTL, demo home
```

---

### 5.2 Dependencies Required

```yaml
dependencies:
  flutter:
    sdk: flutter
  google_fonts: ^6.1.0  # For Cairo and Poppins fonts
  # OR bundle fonts locally (see assets section)

flutter:
  uses-material-design: true
  
  # If bundling fonts locally:
  fonts:
    - family: Cairo
      fonts:
        - asset: fonts/Cairo-Regular.ttf
          weight: 400
        - asset: fonts/Cairo-Medium.ttf
          weight: 500
        - asset: fonts/Cairo-SemiBold.ttf
          weight: 600
        - asset: fonts/Cairo-Bold.ttf
          weight: 700
    - family: Poppins
      fonts:
        - asset: fonts/Poppins-SemiBold.ttf
          weight: 600
  
  assets:
    - assets/icons/        # Status chip dots, tab icons
```

---

## 6. ACCEPTANCE CRITERIA CHECKLIST

Based on Task SH-DS-01 Definition of Done:

### ✅ Verified Against Figma
- [x] Theme, typography, colors, spacing extracted from Figma
- [x] Reusable fields, buttons, cards, status chips match Figma
- [ ] Loading, empty, error states (not on Design System page — requires decision)

### 🔄 To Be Implemented
- [ ] Shared components compile without errors
- [ ] Components are reusable by feature screens
- [ ] A preview/demo screen exists
- [ ] RTL support implemented
- [ ] Accessibility labels provided
- [ ] `flutter analyze` passes
- [ ] Visual review against Figma completed by Alaa

---

## 7. QUESTIONS FOR HUMAN OWNER (ALAA)

### Critical Decisions Required Before Implementation:

1. **Missing Components:**
   - Should I extract loading/empty/error states from `auth` or `client` pages?
   - Or implement generic Material Design versions?

2. **SVG Icons:**
   - Shall I download all status dot and tab bar SVGs now?
   - Preferred storage location: `assets/icons/`?

3. **Font Strategy:**
   - Use `google_fonts` package (requires internet on first load)?
   - Or download and bundle fonts (larger APK, fully offline)?

4. **Shadows/Elevation:**
   - Keep flat design with borders (as extracted)?
   - Or add Material Design elevation?

5. **Additional Variants:**
   - Are there loading/pressed states for buttons not shown in Design System page?
   - Should I check auth/client pages for additional variants?

6. **Glass Effect Testing:**
   - Glass/blur effects work best over patterned backgrounds
   - What background will be used on actual screens?

---

## 8. NEXT STEPS

### Upon Your Approval:

1. **Download Assets:**
   - Extract all SVG icons from Figma temporary URLs
   - Store in `assets/icons/` with organized naming

2. **Create Token Files:**
   - `app_colors.dart` with all extracted colors
   - `app_typography.dart` with Cairo and Poppins styles
   - `app_spacing.dart`, `app_radius.dart`, `app_dimensions.dart`

3. **Build Theme:**
   - `app_theme.dart` with RTL support
   - Custom theme extensions for glass effects

4. **Implement Components:**
   - 3 button variants (Primary, Secondary, Danger) with states
   - Text field with floating label cut effect and 4 states
   - Status chip with 8 status variants
   - Quote card with 2 types
   - Tab bar with Customer/Provider roles
   - Negotiation item with Sender variants

5. **Build Demo Screen:**
   - Scrollable component gallery
   - Organized by component type
   - Show all variants and states

6. **Verification:**
   - Run `flutter analyze`
   - Run `flutter test`
   - Build on Android emulator
   - Visual comparison with Figma screenshot

7. **Documentation:**
   - Component usage documentation
   - Integration guide for feature teams

---

## 9. APPENDIX: FIGMA NODE REFERENCE

| Component | Node ID | Status |
|-----------|---------|--------|
| Button | `1:59` | ✅ All 6 variants extracted |
| Status Chip | `1:72` | ✅ All 8 statuses extracted |
| Quote Card | `1:114` | ✅ Extracted |
| Tab Bar | `1:135` | ✅ Extracted |
| Negotiation Item | `1:292` | ✅ Extracted |
| Input | `111:51` | ✅ All 4 states extracted |

**Figma Session ID:** `136f7762-705d-433b-b93c-43383873b82a`

---

## CONCLUSION

✅ **All Design System components have been successfully extracted and verified from the live Figma file.**  
✅ **Design tokens (colors, typography, spacing, radii) are complete and accurate.**  
✅ **Component specifications include all variants and states.**  
⚠️ **Missing specifications (SVG icons, additional components, effects) are clearly documented.**  
⚠️ **Implementation decisions (font loading, glass effects, RTL) are outlined with recommendations.**

**This report provides a complete, verified foundation for implementing Task SH-DS-01.**

**Awaiting your review and approval to proceed with implementation.**

---

**Prepared by:** Kiro AI Assistant  
**Verification Method:** Direct Figma MCP API extraction  
**Figma File:** `Sodo0v1LRx38E9b7aJMl0o`  
**Report Date:** 2024
