# ShutterBook — UI Specification (Flutter → HTML/CSS)

> Reference spec for recreating the ShutterBook Flutter UI as HTML/CSS.
> Brand identity: **Purple + White**. Offline studio-booking / pipeline manager.
> Mobile-first (single phone-width column). Material 3 under the hood.
>
> Source of truth: `lib/theme/*`, `lib/widgets/**`, `lib/screens/**`.
> This document does **not** change any Flutter code — it only describes it.

---

## PART A — GLOBAL DESIGN SYSTEM (design tokens)

Everything below is centralized in Flutter (`AppColors`, `AppSpacing`, `AppRadius`,
`AppShadows`, `AppTheme`). Recreate these as CSS custom properties **once** and reuse.

### A1. Color palette (`lib/theme/app_colors.dart`)

| Token | Hex | Usage |
|---|---|---|
| `--primary` | `#6C4AB6` | Brand purple — buttons, active nav, accents, highlight cards |
| `--primary-dark` | `#4B2E83` | Gradient end, shadow tint, badge text on light |
| `--primary-light` | `#EEE8FA` | Lavender fill — chips, avatars, summary boxes, count badges |
| `--white` | `#FFFFFF` | Surfaces, on-primary text |
| **Light surfaces** | | |
| `--background` | `#F7F6FA` | Scaffold background (page bg) |
| `--surface` | `#FFFFFF` | Cards, app bar, inputs, sheets |
| `--text-primary` | `#1F1B24` | Primary text (`onSurface`) |
| `--text-secondary` | `#6F6878` | Muted text (`onSurfaceVariant`), hints |
| `--border` | `#E7E2EF` | Dividers, card/input outlines (`outline`) |
| **Dark surfaces** (theme supports dark mode) | | |
| `--background-dark` | `#141019` | Dark scaffold |
| `--surface-dark` | `#20182B` | Dark cards |
| `--text-primary-dark` | `#F3F0F7` | |
| `--text-secondary-dark` | `#B6AEC4` | |
| **Semantic** | | |
| `--success` | `#2EAF62` | Settled balance, "Fully Paid", Add-Payment button |
| `--danger` | `#D64545` | Outstanding balance, errors, logout, notification dot |
| `--warning` | `#E5A928` | Editing stage, pending payments |
| `--info` | `#4285D4` | Booked stage, week-shoots stat |
| **Ad-hoc (used inline, not in AppColors)** | | |
| WhatsApp green | `#25D366` | WhatsApp button (order detail) |
| Ready stage / Engagement | `#9C5FC9` | Pipeline "Ready" badge; category seed |
| Metric green (on gradient) | `#7CF0A8` | "Collected" value in customer summary |
| Metric orange (on gradient) | `#FFC46B` | "Balance" value in customer summary |
| Maternity seed | `#E0879C` | Category default |
| Corporate seed | `#3B7EA6` | Category default |
| Other seed | `#7A7466` | Category default |

**Category → color map** (defaults; live values come from a user-editable store):
`Wedding=#6C4AB6, Reception=#4285D4, Birthday=#2EAF62, Pre-Wedding=#E5A928, Engagement=#9C5FC9, Maternity=#E0879C, Corporate=#3B7EA6, Other=#7A7466`.

**Alpha conventions** (translate to `rgba()` / `color-mix`):
- Badge (unfilled) background = category color @ **14%** alpha.
- Card shadow (light) = `#4B2E83` @ **5–6%**.
- Customer-summary card shadow = `#4B2E83` @ **30%**.
- Avatar on colored card = `#FFFFFF` @ **20%**.
- Stat-card icon circle = its icon color @ **15%**.
- Reminder icon circle = info/warning @ **15%**.
- On-gradient labels = white @ **70–75%**; divider = white @ **25%**.
- Drag handle = `--text-secondary` @ **35%**.

### A2. Spacing scale (`lib/theme/app_spacing.dart`)

`xs=4  sm=8  md=12  lg=16  xl=24  xxl=32` (all px/dp, 1:1).
- Standard **screen edge padding** = `16` all sides (`AppSpacing.screen`).
- Ready-made vertical gaps: gapXs=4, gapSm=8, gapMd=12, gapLg=16, gapXl=24.

### A3. Corner radius (`lib/theme/app_radius.dart`)

`sm=8  md=12  lg=16  xl=24  pill=999`.
- Cards = **16** (`lg`). Inputs / buttons / summary boxes = **12** (`md`).
- Badges / chips = **8** (`sm`). Customer summary hero + bottom sheets top = **24** (`xl`).
- Bottom sheets: top corners only (`border-radius: 24px 24px 0 0`).

### A4. Shadows (`lib/theme/app_radius.dart` → `AppShadows`)

| Name | CSS equivalent |
|---|---|
| Standard card | `box-shadow: 0 5px 14px rgba(75,46,131,0.05);` (light only; none in dark) |
| Theme card (alt) | `0 6px 16px rgba(75,46,131,0.06);` |
| Customer summary hero | `0 10px 20px rgba(75,46,131,0.30);` |

All non-hero cards **also** carry a `1px solid var(--border)` outline in addition to the shadow. App bar has effectively no shadow (elevation 0; `scrolledUnderElevation 0.5`).

### A5. Typography (`lib/theme/app_theme.dart`)

Two font families are named but **not bundled** — they fall back to platform default.
For HTML use a comparable web stack:
- **Heading font** (`DMSerifDisplay`) → serif display, e.g. `'DM Serif Display', Georgia, serif`.
- **Body font** (`DMSans`) → `'DM Sans', system-ui, -apple-system, Segoe UI, Roboto, sans-serif`.

| Role (Flutter textTheme) | Font | Size | Weight | Notes |
|---|---|---|---|---|
| `headlineLarge` | heading | 32 | normal | rarely used |
| `headlineMedium` | heading | 26 | normal | **screen titles** ("Dashboard", "Orders", "Customers") |
| `headlineSmall` | heading | 20 | normal | sheet titles, sub-headers |
| `titleLarge` | body | 18 | 700 | "Orders (n)" section header |
| `titleMedium` | body | 16 | 600 | card titles, customer names |
| `titleSmall` | body | ~14 | 500 (M3) | "Payment History" |
| `bodyLarge` | body | 16 | 400 | |
| `bodyMedium` | body | 14 | 400 | default body / amount rows |
| `bodySmall` | body | 12 | 400 | muted meta, dates, subtitles (color = secondary) |
| `labelLarge` | body | 14 | 600 | `AppSectionTitle` labels |
| App bar title | heading | 22 | normal | per-screen `AppBar` |
| Button label | body | 15 | 700 | elevated buttons |

Notable inline sizes: badge `11/w600`; nav label `11`; stat value `18`; highlight-card label `13`, value `26/w700`; customer-summary name `20/w700`, total `30/w800`, "TOTAL BUSINESS VALUE" `12/w600 letter-spacing 1.2`; splash title `30`.
Line-height: default; privacy paragraphs use `height: 1.5`.

### A6. Component theming defaults (apply globally in CSS)

- **Inputs**: filled white; `1px solid --border`; radius `12`; focus border `1.5px --primary`; content padding `14px 14px`. Label floats (Material). Prefix icons `20px`.
- **Elevated button**: bg `--primary`, text white, radius `12`, padding `15px 20px`, weight 700, no shadow.
- **Outlined button**: text `--primary`, `1.4px --primary` border, radius `12`, padding `13px 18px`, weight 600.
- **Text button**: `--primary` text, no bg.
- **Chip**: surface bg, `1px --border`, radius `8`.
- **FAB**: `--primary` circle, white icon.
- **Snackbar**: floating, bg `--primary-dark`, white text, radius `12`.
- **Divider**: `1px --border`.
- **Bottom nav**: surface bg; selected `--primary`; unselected `--text-secondary`; labels always shown.

---

## PART B — REUSABLE COMPONENTS (build these first)

Each maps to one CSS class / small template. Screens are composed almost entirely from these.

### B1. `AppCard` — the universal container
- White surface, radius **16**, `1px --border`, card shadow (light only), `InkWell` ripple on tap.
- Default inner padding **16** all; default outer margin **bottom 12**.
- HTML: `<div class="card">` (or `<button class="card">` when tappable).

### B2. `AppButton` — primary/secondary CTA
- Wraps elevated (primary) or outlined (`secondary=true`).
- `expand=true` ⇒ `width:100%`. Optional leading icon `18px` + `8px` gap. Centered row.
- Loading state ⇒ 20×20 white spinner replaces label.

### B3. `AppStatusBadge` — pill
- Padding `10px h / 4px v`, radius **8**, text `11/w600`.
- `filled=false` ⇒ bg = color @14%, text = color. `filled=true` ⇒ bg = color, text = white.
- Used for: category tags, pipeline status, "Fully Paid".

### B4. `AppTextField` / `AppSearchBar`
- Text field: themed input (see A6), optional prefix/suffix icon, floating label.
- Search bar: row = `[expanded input with search prefix]` + optional square **filter button**
  (`12px` padding icon `Icons.tune 22px`; active ⇒ `--primary` bg + white icon, else `--primary-light` bg + `--primary` icon; radius 12). Input is dense: `contentPadding vertical 12`.

### B5. `AppSectionTitle`
- `labelLarge` (14/w600), default `padding-bottom: 8`. Small group header above form fields/sections.

### B6. `AppEmptyState`
- Centered column: circular icon chip (`--primary-light` bg, `20px` padding, icon `40px --primary`) → gap 16 → title (`titleMedium`, centered) → gap 8 → optional message (`bodySmall`, centered) → gap 16 → optional action. Outer padding 24.

### B7. `AppAmountRow`
- `space-between` row: label (`bodyMedium`) + value (`bodyMedium/w700`). Vertical padding 2.
- `isBalance=true` ⇒ value red if `>0`, green if `≤0`. Money format: `₹` + thousands, **no decimals**, `en_IN` grouping (e.g. `₹1,20,000`).

### B8. `AppLoading`
- Centered `--primary` circular spinner, padding 32.

### B9. `StudioLogo`
- Circle avatar (`size` px). If a saved image path exists → cover image; else `--primary` circle with the business initial (white, `w700`, `size*0.44`), or a white camera icon (`size*0.5`) when no name.

### B10. `AppHeader` (shared top app bar, `widgets/app_header.dart`)
- Surface bg, height ≈ 56 (`kToolbarHeight`), no shadow. Left: `StudioLogo(36)` + `10px` gap + column [business name `titleMedium`, ellipsis] over ["Studio Manager" `bodySmall`].
- Right actions: **notifications** icon (`Icons.notifications_outlined`) with red count bubble (top-right, `#D64545` circle, min 16×16, white `9px/bold`), **settings** (`Icons.settings_outlined`), **profile** (`Icons.account_circle_outlined`), then 4px pad.

### B11. `MainShell` — root scaffold with bottom nav + FAB (`widgets/main_shell.dart`)
- Body = one of 4 tabs (kept alive, `IndexedStack`).
- **BottomAppBar** height **64**, surface bg, with a **circular notch** for the center FAB (`notchMargin 8`).
- Nav order (5 slots): **Calendar · Orders · [FAB gap 48] · Customers · Dashboard**.
  Each item = `InkWell` → column [icon `24` (outline/filled variants), gap 2, label `11`]; selected ⇒ `--primary` + `w600`, else `--text-secondary` + `w400`. Items are equal-width (`Expanded`).
- **Center FAB**: circular `--primary`, white `+` icon `30px`, docked centered over the notch; opens New Booking sheet for today.

Tab index → screen: `0 Calendar, 1 Orders, 2 Customers, 3 Dashboard(Home)`.

---

## PART C — SCREEN-BY-SCREEN SPEC

Coordinate note: padding written as `LTRB` = left, top, right, bottom. All numbers are px/dp.

### C0. App structure / navigation
- Launch → **Splash** (600ms) → if logged in **MainShell**, else **Login**.
- MainShell hosts the 4 primary tabs + shared `AppHeader` + bottom nav + FAB.
- Secondary screens are pushed as full pages (own `AppBar` with back): Settings, Profile,
  Notifications, Category Config, Feedback, Privacy, Upgrade Pro, Order Detail, Pipeline,
  Register, Forgot Password. Bottom sheets: New Booking, Add Payment, Filter Orders, pickers.

---

### C1. Splash (`splash_screen.dart`)
- **Layout**: full-screen `--primary` background, centered column (min height).
- Circle avatar r=40 white bg → camera icon `Icons.camera_alt_rounded 40 --primary`.
- gap 18 → "ShutterBook" (heading serif, **30**, white) → gap 6 → "Photography Studio Manager" (**13**, `--primary-light`).
- No shadows; purely centered. Responsive = flex-center on viewport.

### C2. Login (`auth/login_screen.dart`)
- **Layout**: SafeArea → padding `24h / 16v` → `Form` → scrollable list.
- Top spacer 40 → centered circle avatar r=36 (`--primary` bg, white camera icon 34) → gap 16
  → "ShutterBook" `headlineMedium` → gap 4 → "Welcome back to your studio" `bodySmall` → gap 32.
- Field: **Email or Phone** (prefix `person_outline 20`). gap 12.
- Field: **Password** (prefix `lock_outline 20`, suffix visibility toggle `visibility(_off)_outlined`, obscured).
- Optional inline error text `--danger` (gap 8 above) — "Invalid credentials. Please try again."
- Right-aligned **Forgot Password?** text button. gap 8.
- **Login** primary button (full width). gap 12. **Create a new account** secondary (outlined) button.
- Validator text: "This field is required".

### C3. Register (`auth/register_screen.dart`)
- **AppBar** "Register". SafeArea → padding `24h / 8v` → `Form` list.
- spacer 8 → "Set up your studio" `headlineSmall` → gap 4 → "This information appears in your app header." `bodySmall` → gap 16.
- Section **Business details** (`AppSectionTitle`): fields → Business / Studio Name; gap12 → Address *(optional, 2 lines)*; gap12 → Owner Name *(optional)*. gap 16.
- Section **Account**: Email; gap12 → Phone; gap12 → Password (obscured); gap12 → Confirm Password (obscured). gap 24.
- **Register** primary button. gap 12. "Already have an account? Login" text button.
- Validators: "This field is required", "Passwords do not match". Snackbars for duplicate / success.

### C4. Forgot Password (`auth/forgot_password_screen.dart`)
- **AppBar** "Forgot Password". SafeArea → padding `24h / 16v` → list. 3-step state machine, initial gap 16.
- **Step Email**: "Enter your account email" `titleLarge` → gap16 → Email field → gap20 → full-width **Verify** button.
- **Step OTP**: "Enter OTP" `titleLarge` → gap8 → "Enter the 6-digit code sent to {email}" `bodyMedium` → gap4 → "(Prototype mode: the code is 123456)" `bodySmall italic` → gap16 → OTP field (maxLength 6) → gap20 → **Verify**.
- **Step New Password**: "Reset Password" `titleLarge` → gap16 → New Password → gap14 → Confirm Password → gap20 → **Reset Password**.
- Optional error `--danger` (gap 12 above). Buttons are full-width elevated.

### C5. Dashboard / Home (`home/home_screen.dart`) — tab 3
- **No own AppBar** (uses shared `AppHeader`). SafeArea → ListView padding **16**.
- "Dashboard" `headlineMedium` → gap 4 → "Your studio at a glance" `bodySmall` → gap 16.
- **Highlight card** (full width, `--primary` bg, radius 16, padding 18): row = circle avatar r=26 (white@20% bg, `today_outlined 26` white) + gap16 + expanded column [ "Today's Orders" `13 --primary-light`, gap2, value `26/w700` white, supporting `12 --primary-light` ] + trailing `chevron_right --primary-light`. Tappable → today's orders. gap 12.
- **2×2 stat grid** (`GridView.count` crossAxisCount 2, gaps 12/12, `childAspectRatio 1.2`, non-scrolling):
  each **stat card** = surface, radius16, border, padding 16; column [ circle icon chip (icon color @15% bg) top, spacer, value `titleLarge/18`, gap2, label `bodySmall` (max 2 lines, ellipsis) ].
  1. **This Week's Shoots** — `camera_alt_outlined 20`, `--info`.
  2. **Pending Payments** — `payments_outlined 20`, `--warning` (count + total ₹).
  3. **This Month's Bookings** — `event_available_outlined 20`, `--success`.
  4. **This Month's Revenue** — `trending_up 20`, `--primary` (₹ amount).

### C6. Orders (`orders/orders_screen.dart`) — tab 1
- Dual mode: as tab (SafeArea) **or** as pushed "Pending Payments" page (`onlyWithBalance` ⇒ own Scaffold + AppBar).
- Header padding `16,12,16,8`: row [ "Orders" `headlineMedium` (expanded) + **Pipeline** text-button (`view_kanban_outlined 18`) ] then `AppSearchBar` (hint "Search keywords…", with **filter** button `Icons.tune`).
- Optional **Clear filters** text-button (`close 16`) when filters active (right-aligned, `16h` pad).
- List: `ListView.builder`, padding `16,4,16,90` (bottom clears FAB). Empty ⇒ `AppEmptyState`
  (icon `receipt_long_outlined`; "No orders yet"/"Create your first booking using the + button." or "No matching orders"/"Try adjusting your search or filters.").
- **Order card** (`AppCard` variant, margin-bottom 12, padding 16): a **row of two columns**:
  - **Left (expanded)**: customer name `titleMedium/w700`; phone `bodySmall` (optional); gap10;
    `Wrap(6/6)` of category **badges**; optional venue row [`place_outlined 14` secondary + gap4 + venue `bodySmall` ellipsis].
  - gap-w 12.
  - **Right**: date `bodySmall`; gap10; **Amount** row (label `bodySmall` secondary + value `bodyMedium/w700 --primary`); gap2; **Balance** row (value red if `>0`, else green); gap10; then either green **Add Payment** button (`--success` bg, white, `add 16`) if balance`>0`, or **Fully Paid** badge (`--success`).
- **Filter sheet** (bottom sheet): title "Filter Orders" + 3 dropdowns (Event category / Pipeline stage / Payment status: All · Pending balance · Fully paid) + **Apply Filters** button.

### C7. Order Detail (`orders/order_detail_screen.dart`)
- **AppBar** "Order Details". ListView padding `16,16,16,32`.
- **Customer summary hero** (`Container`, radius **24**, **linear gradient** `--primary → --primary-dark` topLeft→bottomRight, shadow `0 10px 20px rgba(75,46,131,.30)`, padding 20):
  - Row: circle avatar r=24 (white@20% bg, initials `18/w700` white) + gap-w14 + expanded column [ name `20/w700` white; optional row (`phone 14` white70 + gap6 + phone white70); order-count `12` white70 ].
  - gap 18 → "TOTAL BUSINESS VALUE" `12/w600 white@75% letter-spacing 1.2` → gap4 → total `30/w800` white → divider (white@25%, `14v` padding) → row of two **metrics** (each expanded): "Collected" (label white@75% `12`, value `18/w700` **#7CF0A8**) | "Balance" (value **#FFC46B** if `>0` else **#7CF0A8**).
- gap 16 → row ["Orders" `titleLarge` + gap-w8 + "(n)" `bodyMedium` secondary] → gap 12.
- Per order → **expandable order tile** (`AppCard`, margin-bottom 12):
  - **Header (tap to toggle)** padding 16: row [ event-types `titleMedium` (expanded) + date `bodySmall` + gap-w6 + `expand_more/less` secondary ]; gap8; row of badges [ pipeline-status badge + event-type badges (6px gaps) ]; divider (height 22); `AppAmountRow` **Amount**; `AppAmountRow` **Balance**.
  - **Expanded body** padding `16,0,16,16`: "Payment History" `titleSmall` → gap8 → payment lines; then **summary box** (`--primary-light` bg, radius 12, padding 12) with `AppAmountRow` Total/Paid/Balance; gap12 → **Add Payment** (full-width, `add 18`) if balance`>0` else right-aligned **Fully Paid** badge; gap10 → row [ **Share Invoice** outlined (expanded, `share_outlined 18`) + gap-w10 + **WhatsApp** square button (`#25D366` bg, radius 12, padding 12, `chat 22` white) ].
  - **Payment line**: row [ `check_circle 16 --success` + gap-w8 + expanded column(label `bodyMedium`, date `bodySmall`) + amount `bodyMedium/w700` ], vertical padding 5. Empty ⇒ "No payments recorded yet." `bodySmall`.

### C8. Customers (`customers/customers_screen.dart`) — tab 2
- Dual mode like Orders (tab SafeArea vs pushed "Pending Payments" Scaffold).
- Header padding `16,12,16,8`: "Customers" `headlineMedium` (tab mode) → gap8 → `AppSearchBar` (no filter button).
- List `ListView.builder` padding `16,4,16,90`. Empty ⇒ `AppEmptyState` (`people_outline`; "No customers yet"/"Customers are added when you create a booking with +." or "No matching customers"/"Try a different search.").
- **Customer card** (`AppCard`, margin-bottom 12, padding 16, tap to expand):
  - Row [ expanded column(name `titleMedium`, phone `bodySmall`) + `expand_more/less` if has orders ].
  - Optional gap10 + `Wrap(6/6)` category badges.
  - If has orders: divider (height 22) + `AppAmountRow` **Amount** + `AppAmountRow` **Balance**; else "No orders yet" `bodySmall` (top pad 8).
  - gap10 → **Fully Paid** badge (if balance ≤0) **or** full-width **Add Payment** button (`add`).
  - **Expanded**: top-pad 8 + list of **order rows** — inner container (radius **10**, `surfaceContainerHighest@40%` bg, margin-bottom 10, padding 12): row [ expanded `Wrap(6)` of `#EventType` text `12` colored + date `bodySmall` ]; optional venue `bodySmall`; gap6; `AppAmountRow` Total/Paid/Balance; if balance`>0` gap8 + full-width **Add Payment** outlined button.
- If a customer has **multiple** outstanding orders, tapping Add Payment opens a **"Which order?"** bottom sheet (list tiles: event types / date / outstanding in red).

### C9. Calendar (`calendar/calendar_screen.dart`) — tab 0
- SafeArea → column, two regions.
- **Top**: month-nav row padding `8h/4v` [ `chevron_left` IconButton + expanded centered `Wrap(6)` month-year header `16/w600` + `chevron_right` IconButton ]; then **SfCalendar** month view, **height 320**, `headerHeight 0`, appointments shown as **indicators** (dots colored per category), today highlight `--primary`, transparent cell borders, selection = `--primary`@14% fill + 1.5px border radius 8. View-header weekday labels `12/w600`; month-cell day numbers `15/w600`.
  - HTML: build a static month grid (7-col) with colored dots per booking; nav arrows switch month; tapping a day selects it.
- **Divider** (1px).
- **Bottom (expanded)**: header padding `16,12,16,6` [ selected full date `titleMedium` (expanded) + **Book** text-button (`add`) ]; then list of the day's events.
  - Empty ⇒ `AppEmptyState` (`event_available_outlined`; "No bookings on this day"/'Tap "Book" to add one.').
  - **Day event card** (radius **14**, margin-bottom 10, `IntrinsicHeight` row): **left accent stripe** width **5** (category color, left corners rounded) + expanded content padding 14 [ time `bodySmall/w600` accent color; gap2; event-types `titleMedium`; customer `bodyMedium`; optional venue row (`place_outlined 14` + gap4 + venue `bodySmall` ellipsis); gap8; pipeline-status **badge** ].
- Month/Year pickers = modal grids/lists.

### C10. New Booking (`calendar/new_booking_form.dart`) — bottom sheet
- `showModalBottomSheet` → `DraggableScrollableSheet` (init **0.9**, min 0.5, max 0.95) → `Form` → ListView padding `20,12,20,24`.
- **Drag handle**: centered `40×4`, `--text-secondary`@35%, radius 2, margin-bottom 16.
- "New Booking" `headlineSmall` → gap 16.
- **Customer** section: default = dropdown "Select existing customer" (items `Name · phone`) + gap8 + **New Customer** text-button (`person_add_alt_1 18`). Toggled = Name field + gap10 + Phone field + gap8 + "Choose existing customer instead" text-button. gap 16.
- **Event Type** section: `Wrap(8/8)` of **FilterChips** (multi-select; selected ⇒ category color @25% bg + colored check + colored border). gap 16.
- **Event Date** section: `InkWell` → `InputDecorator` row [ `calendar_today 18 --primary` + gap-w10 + full date text ] (opens date picker: −365d … +730d). gap 16.
- **Venue / Location** field. gap 16.
- Row [ **Total Amount (₹)** (expanded) + gap-w12 + **Advance Amount (₹)** (expanded) ]. gap 16.
- **Notes** field (3 lines). gap 16.
- **Documents / Reference** section: row [ "Document name / reference number" field (expanded) + gap-w8 + `add_circle` IconButton `--primary` ]; then `Wrap(6/6)` of deletable **Chips**.
- gap 28 → **Save Booking** primary button (`check 18`).
- Validators: Required / Invalid amount / "Maximum 6 bookings per day" / "Select at least one event type" / "Advance cannot exceed total amount" / name & customer selection. Success snackbar "Booking created".

### C11. Pipeline (`pipeline/pipeline_screen.dart`)
- **AppBar** "Pipeline". SafeArea → padding `8v` → **Kanban board** (`AppFlowyBoard`), horizontally scrollable, **column width fixed 264**.
- 5 columns in order: **Booked (#4285D4) · Shoot Done (#6C4AB6) · Editing (#E5A928) · Ready (#9C5FC9) · Delivered (#2EAF62)**.
- **Column header** padding `12h/10v`: row [ status dot `10×10` circle (status color) + gap-w8 + status label `titleMedium/15` + gap-w6 + count pill (`--primary-light` bg, radius 10, padding `8h/2v`, text `12/w600 --primary-dark`) ].
- **Card** padding 12: column [ customer name `titleMedium/14`; gap6; row(`event 13` grey + gap4 + date `bodySmall`); optional gap3 + row(`place_outlined 13` grey + gap4 + venue ellipsis); gap8; `Wrap(6/4)` category badges ].
- **Interactions**: drag card between columns ⇒ change pipeline status; tap card ⇒ bottom sheet (padding 20) [ customer `headlineSmall`; gap8; full date; optional venue `bodySmall`; gap12; row "Current stage: " + status badge; gap20; full-width **Move to {next}** button, or "This order has reached the final stage." ].
- HTML: horizontal flex of fixed-width columns, each a vertical card list; drag-drop optional (can be static or use HTML5 DnD).

### C12. Settings (`settings/settings_screen.dart`)
- **AppBar** "Settings". ListView, top gap 8.
- **Rows** = `ListTile` with circular leading icon chip + title (+ subtitle) + trailing `chevron_right`.
  - Default tile: leading chip `--primary-light` bg + `--primary` icon; title `w500`.
  - Highlighted tile (**Upgrade to Pro**, `workspace_premium_outlined`): leading chip `--primary` bg + white icon; title `w700`; subtitle "Unlock premium studio features".
- **Section labels** (`bodySmall/w700 letter-spacing 0.5`), padding `16,16,16,4`: **Appearance** (Theme `palette_outlined`; Language `language`) · **Studio** (Category Configuration `category_outlined` — "Manage event types & colours"; Notifications `notifications_outlined` — "Reminders & alerts") · **More** (Share App `ios_share`; Help & Support `help_outline`; Feedback `rate_review_outlined`; Privacy Policy `privacy_tip_outlined`).
- Divider (height 24) → **Logout** tile (`logout` + text both `--danger/w600`) → bottom gap 24.
- Dialogs: Theme (Light/Dark radios), Language (English / ಕನ್ನಡ), Share (alert), Logout confirm.

### C13. Category Configuration (`settings/category_config_screen.dart`)
- **AppBar** "Category Configuration". **Extended FAB** (`add`, "Add").
- Empty ⇒ `AppEmptyState` ("No categories"/"Add your first event category.").
- Else `ListView.separated` padding 16, separators 4: each = `AppCard`/Card → `ListTile` [ leading **28×28 color circle** (category color) + title category name + trailing row(`edit_outlined 20`, `delete_outline 20 --danger`) ].
- **Editor sheet**: heading "Add/Edit Category" `headlineSmall`; **Category name** field; "Colour" label; `Wrap(12/12)` of **10 color swatches** (circle; selected ⇒ 3px `--text-primary` border + white `check 20`); **Save** button. Palette = primary, primary-dark, info, success, warning, danger, #9C5FC9, #E0879C, #3B7EA6, #7A7466. Sheet bottom padding respects keyboard.
- Delete dialog: `Delete "{name}"?` / "Existing orders keep their tags…".

### C14. Feedback / Help & Support (`settings/feedback_screen.dart`)
- **AppBar** = passed title ("Feedback" or "Help & Support"). `Form` → ListView padding 20.
- "We would love to hear from you" `titleMedium` → gap 24 → **Name** → gap12 → **Email / Phone** → gap12 → **Subject** → gap12 → **Message** (5 lines) → gap 24 → **Submit** button (`send`).
- All required. Success dialog "Thank you!".

### C15. Notifications (`settings/notifications_screen.dart`)
- **AppBar** "Notifications". ListView padding 16.
- **Daily banner** (`Container`, `--primary` bg, radius 16, padding 16): row [ circle avatar white bg + `today --primary` + gap-w14 + expanded column("Today's Orders" `16/w700` white, subtitle white via `--primary-light`: "{n} booking(s) scheduled today." / "No bookings scheduled today.") ]. gap 20.
- "Alerts & Reminders" `titleMedium` → gap 8.
- Empty ⇒ `AppEmptyState` ("You are all caught up"/"Daily shoot reminders and 3 & 6-month customer follow-ups will appear here.", top pad 40).
- Else reminder cards (Card→ListTile): leading circle (today-kind `--info`@15% + `camera_alt_outlined 20 --info`; other-kind `--warning`@15% + `history 20 --warning`), title, subtitle, trailing date `bodySmall`.

### C16. Privacy Policy (`settings/privacy_policy_screen.dart`)
- **AppBar** "Privacy Policy". ListView padding 20.
- "Your data stays on your device" `headlineSmall` → gap 16 → 4 paragraphs (`bodyMedium`, `line-height 1.5`, each margin-bottom 14) → gap 8 → "Last updated: prototype build" `bodySmall`.

### C17. Upgrade to Pro (`settings/upgrade_pro_screen.dart`)
- **AppBar** "Upgrade to Pro". ListView padding 20.
- **Hero** (`Container`, radius 20, **gradient** `--primary → --primary-dark` topLeft→bottomRight, padding 24): centered column [ circle avatar r=32 white bg + `workspace_premium 34 --primary`; gap12; "ShutterBook Pro" `24/w700` white; gap4; "Everything you need to run a busy studio" `--primary-light` centered ]. gap 24.
- "What you get" `titleMedium` → gap 8 → **5 benefit rows** (each vertical pad 8): circle avatar r=20 (`--primary-light` bg + `--primary` icon 20) + gap-w14 + expanded column(title `titleMedium`, desc `bodySmall`):
  1. Cloud Backup & Sync (`cloud_done_outlined`), 2. Invoices & Reports (`picture_as_pdf_outlined`), 3. Team Access (`groups_outlined`), 4. Automated Reminders (`sms_outlined`), 5. Advanced Branding (`palette_outlined`).
- gap 24 → **Upgrade to Pro** button (`workspace_premium`) → gap 8 → centered "No payment is taken in this prototype." `bodySmall`. Tap ⇒ "Coming Soon" dialog.

### C18. Profile (`profile/profile_screen.dart`)
- **AppBar** "Profile". ListView padding 20.
- Centered `StudioLogo(84)` → gap 8 → centered "Logo uploads arrive in the production version" `bodySmall` → gap 24.
- Section **Business**: Business / Studio Name; gap12 → Address (2 lines); gap 16.
- Section **Account**: Owner Name; gap12 → Email; gap12 → Phone; gap12 → New Password (leave blank to keep current); gap 24.
- **Save Changes** button (`check`). Validation "Email cannot be empty"; snackbar "Profile updated".

### C19. Add Payment (`payments/add_payment_sheet.dart`) — bottom sheet
- `showModalBottomSheet`, padding `20,16,20,24` (+ keyboard inset).
- Centered **drag handle** `40×4` (radius 2, `--text-secondary`@35%, margin-bottom 16).
- "Add Payment" `headlineSmall` → gap 12.
- **Summary box** (`--primary-light` bg, radius 12, padding 12): `AppAmountRow` Total / Paid / Balance(isBalance). gap 16.
- **Amount (₹)** field (prefix `currency_rupee 18`, hint "Up to {balance}"). gap 12.
- Row [ **Date** picker `InkWell`/`InputDecorator` (`calendar_today 16 --primary`) (expanded) + gap-w12 + **Type** dropdown (Advance / Balance) (expanded) ].
- Optional error `--danger` (gap 8 above): "Enter a valid amount" / "Amount exceeds the outstanding balance of {x}".
- gap 16 → **Save Payment** button (`check`). Snackbar "Payment of {x} recorded".

---

## PART D — FLUTTER → HTML/CSS MAPPING

### D1. Widget → element/technique

| Flutter | HTML / CSS |
|---|---|
| `Scaffold` | page wrapper `<div class="screen">` (bg `--background`); sticky header + scroll body |
| `AppBar` / `AppHeader` | `<header class="appbar">` sticky top, surface bg, flex row |
| `SafeArea` | body padding using `env(safe-area-inset-*)` |
| `Column` | `display:flex; flex-direction:column` |
| `Row` | `display:flex; flex-direction:row; align-items:center` |
| `Expanded` / `Flexible` | `flex:1` (Spacer ⇒ `margin-left:auto` or `flex:1` gap) |
| `Stack` / `Positioned` | `position:relative` + `position:absolute` |
| `ListView` (+ builder) | scroll container `overflow-y:auto`; children stacked; `padding` per screen |
| `GridView.count(2, ratio 1.2)` | `display:grid; grid-template-columns:repeat(2,1fr); gap:12px;` cards use `aspect-ratio:1.2` |
| `Wrap(spacing,runSpacing)` | `display:flex; flex-wrap:wrap; gap: run spacing`; item margins = spacing |
| `SizedBox(h/w)` | fixed margin / spacer div, or `gap` on flex parent |
| `Padding` / `EdgeInsets` | `padding` (LTRB order) |
| `Container(decoration)` | `<div>` with bg/border/radius/shadow |
| `Card` / `AppCard` | `.card` (radius16, border, shadow) |
| `Material`+`InkWell` | `<button>`/`<a>` with `:hover`/`:active`; ripple ≈ subtle bg change |
| `CircleAvatar` | `.avatar{border-radius:50%; display:grid; place-items:center}` |
| `Divider` | `<hr>` or `border-top:1px solid var(--border)` |
| `Icon(Icons.*)` | inline SVG icon set (Material Symbols outline/filled) sized via `width/height` |
| `Image.file` | `<img style="object-fit:cover">` inside clipped circle |
| `TextField`/`AppTextField` | `<input>`/`<textarea>` + floating-label wrapper |
| `DropdownButtonFormField` | styled `<select>` |
| `FilterChip` | toggle `<button>`/`<label><input type=checkbox>` with selected state |
| `Chip(onDeleted)` | pill with × button |
| `ElevatedButton` / `AppButton` | `.btn-primary` (full-width when `expand`) |
| `OutlinedButton` | `.btn-outline` |
| `TextButton` | `.btn-text` |
| `FloatingActionButton` | fixed circular button; center-docked variant over nav notch |
| `BottomAppBar` + notch | fixed bottom bar; notch ≈ CSS mask/`clip-path` or a raised FAB overlapping |
| `BottomNavigationBar` | `<nav>` flex, equal-width items |
| `showModalBottomSheet` | slide-up panel (`position:fixed; bottom:0`), radius `24 24 0 0`, backdrop |
| `DraggableScrollableSheet` | sheet with `max-height:95vh; height:90vh; overflow:auto` (drag optional) |
| `SnackBar` | toast: fixed, floating, `--primary-dark` bg, radius 12 |
| `AlertDialog`/`SimpleDialog` | centered modal + backdrop |
| `SfCalendar` (month) | static 7-col CSS grid; appointment dots per cell |
| `AppFlowyBoard` (kanban) | horizontal flex of fixed-width (264px) columns, each a card list; HTML5 DnD optional |
| `AppStatusBadge` | `.badge` pill (radius8, 11/600) |
| `AppEmptyState` | centered `.empty` block |
| `CircularProgressIndicator` | CSS spinner (border-based) |
| `Theme.of(context).textTheme.X` | corresponding `.text-*` utility class (see A5) |
| `withValues(alpha:a)` | `rgba()` / `color-mix(in srgb, C X%, transparent)` |
| `LinearGradient` | `background: linear-gradient(135deg, --primary, --primary-dark)` |

### D2. Recommended CSS variable block (drop-in)

```css
:root{
  --primary:#6C4AB6; --primary-dark:#4B2E83; --primary-light:#EEE8FA; --white:#fff;
  --background:#F7F6FA; --surface:#fff; --text-primary:#1F1B24; --text-secondary:#6F6878;
  --border:#E7E2EF;
  --success:#2EAF62; --danger:#D64545; --warning:#E5A928; --info:#4285D4;
  --whatsapp:#25D366; --ready:#9C5FC9;
  --r-sm:8px; --r-md:12px; --r-lg:16px; --r-xl:24px; --r-pill:999px;
  --s-xs:4px; --s-sm:8px; --s-md:12px; --s-lg:16px; --s-xl:24px; --s-xxl:32px;
  --shadow-card:0 5px 14px rgba(75,46,131,.05);
  --shadow-hero:0 10px 20px rgba(75,46,131,.30);
  --font-head:'DM Serif Display',Georgia,serif;
  --font-body:'DM Sans',system-ui,-apple-system,'Segoe UI',Roboto,sans-serif;
}
```

### D3. Responsive behavior

- The app is **mobile-first, single column**. There are **no** `LayoutBuilder`/`MediaQuery`
  breakpoints in the screens — responsiveness comes entirely from flex (`Expanded`), `Wrap`,
  and scrollable lists. Recreate at a phone width (~**390–430px**), centered on larger screens
  (`max-width` frame). Only genuinely fluid pieces: the 2-col stat grid, wrapping badge/chip
  rows, and two-up form fields (amounts, date+type) which are 50/50 via `Expanded`.
- Keyboard insets (`MediaQuery.viewInsets.bottom`) on sheets ⇒ ensure sheets scroll and lift
  above the on-screen keyboard.
- Text overflow: names/venues use ellipsis (`text-overflow:ellipsis; white-space:nowrap; overflow:hidden`).

### D4. Assets & icons

- **No bundled fonts** (folder `assets/fonts/` empty) and **no image assets** — logo is
  generated (initial letter or camera icon). Use a **web font pairing** (DM Serif Display + DM Sans)
  and an **inline SVG Material Symbols** set. Icon inventory (outline unless noted):
  `camera_alt(_rounded/_outlined)`, `person_outline`, `lock_outline`, `visibility(_off)_outlined`,
  `settings_outlined`, `account_circle_outlined`, `notifications_outlined`, `add`, `search`, `tune`,
  `close`, `view_kanban_outlined`, `receipt_long(_outlined)`, `place_outlined`, `chevron_right/left`,
  `today(_outlined)`, `payments_outlined`, `event_available_outlined`, `trending_up`, `phone`,
  `expand_more/less`, `check`, `check_circle`, `share_outlined`, `chat`, `calendar_today`, `event`,
  `people(_outline)`, `person_add_alt_1`, `add_circle`, `currency_rupee`, `workspace_premium(_outlined)`,
  `palette_outlined`, `language`, `category_outlined`, `ios_share`, `help_outline`,
  `rate_review_outlined`, `privacy_tip_outlined`, `logout`, `cloud_done_outlined`,
  `picture_as_pdf_outlined`, `groups_outlined`, `sms_outlined`, `history`, `send`, `edit_outlined`,
  `delete_outline`, `dashboard(_outlined)`, `calendar_month(_outlined)`.

### D5. Formatting rules
- **Currency**: `₹` prefix, `en_IN` grouping, **no decimals** (e.g. `₹1,20,000`).
- **Dates**: `d MMM yyyy`, full `EEEE, d MMM yyyy`, short `d MMM`, time `h:mm a`.
