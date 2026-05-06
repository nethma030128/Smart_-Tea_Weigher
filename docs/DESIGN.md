# iot_tea — Design System & UI/UX Direction

This document captures the new UI/UX direction, a compact design system (tokens + components), and wireframe notes for the key flows.

## Goals
- Modern, calm visual style with emphasis on legibility and approachable controls.
- Consistent spacing, radii, and elevation across screens.
- Small reusable component set (AppButton, AppInput, AppCard) to enforce consistency.
- Mobile-first, accessible colors/contrast, and platform-aware authentication UX.

## Color Palette
- Primary: Deep Green — #2E7D32 (App brand/primary actions)
- Accent: Tea Orange — #F57C00 (accent actions, warnings)
- Background (light): Pale Green — #E8F5E9
- Surface / Card: White — #FFFFFF
- Neutral: Grey range for text and disabled states

Semantic tokens (in code under `AppTheme`):
- `primaryGreen` (main brand)
- `lightGreen` (scaffold background)
- `accentOrange` (primary accent)

## Typography
- Heading (H1): 24–28sp, weight 700
- Heading (H2): 20sp, weight 600
- Body: 14–16sp, weight 400
- Button: 14–16sp, weight 600, letterSpacing 0.15

These are available as `AppTheme.heading`, `AppTheme.body`, `AppTheme.buttonText` tokens.

## Spacing & Geometry
- spacingSmall: 8.0
- spacingMedium: 16.0
- spacingLarge: 24.0
- cornerRadiusSmall: 8.0
- cornerRadiusMedium: 12.0
- elevationCard: 2.0

Use these tokens (e.g., `AppTheme.spacingMedium`) instead of hard-coded numbers.

## Components
- AppCard: rounded surface for grouping content (12dp radius, elevation 2)
- AppInput: consistent input field with 8dp radius and focused border color = `primaryGreen`
- AppButton: filled button using `accentOrange` with 8dp radius and 14–16sp bold text

## Key Screens & Wireframes
- Login
  - Center card with toggle for "Email" / "Phone (OTP)" at top
  - Inputs stacked with 16px spacing, primary CTA at bottom
  - Secondary links (Forgot password) and small social row
- Dashboard
  - Top app bar with short status summary
  - Grid/list of cards for live devices, quick actions
- Live View
  - Large primary card showing camera/sensor feed
  - Secondary cards for controls and recent logs
- Reports
  - Filters across top, list of report cards below

## Accessibility Considerations
- Ensure text contrast >= AA for normal text.
- Minimum tappable area: 44x44 dp for interactive elements.
- Provide semantic labels for icons and buttons.

## Notes on Authentication UX
- Phone OTP should provide clear instructions, show resend cooldown, and show alternative email sign-in.
- On Android, auto-retrieval can fill the code; on web use reCAPTCHA (Firebase) flow.

## How to use
- Update the tokens in `lib/themes/app_theme.dart` to tune colors/spacing.
- Use `AppButton`, `AppInput`, and `AppCard` widgets from `lib/widgets/` for consistent look-and-feel.

---

For next steps: apply these tokens across `dashboard`, `live_view`, and `reports` screens by replacing local paddings, radii, and button styles with the shared tokens in `AppTheme` and the component library.
