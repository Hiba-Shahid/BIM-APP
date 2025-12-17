# BIM - Body Intelligence & Meals

A beautiful Flutter mobile application UI for BIM (Body Intelligence & Meals) built with Material Design 3.

## Features

### ✨ UI Components
- **Material 3 Design System** with custom color palette
- **Light/Dark Theme Support** with automatic system detection
- **Responsive Layouts** for various screen sizes
- **Accessibility** compliant with proper contrast and tap targets
- **Smooth Animations** and transitions

### 📱 Screens Implemented

#### Authentication
- **Register Screen** - Create account with validation
- **Login Screen** - Sign in with error handling

#### Home Dashboard
- **Home Screen** - Complete dashboard featuring:
  - Daily calorie progress bar with animation
  - Weather widget with location and conditions
  - Meal of the day card with nutrition info
  - Capture food button for camera integration
  - Quick stats section (weekly overview)
  - Bottom navigation with 5 tabs (Home, Diet, Capture, Library, Profile)

#### Onboarding Flow
1. **Personal Info** - Name, height, weight with metric/imperial toggle
2. **Health Goals** - Lose, gain, or maintain weight
3. **Activity Level** - Interactive slider with visual feedback
4. **Diet Type** - Vegetarian or non-vegetarian preference
5. **Location** - Auto-detect or manual country selection
6. **Weather Integration** - Local weather with meal customization toggle
7. **Summary** - Review and confirm all settings

#### Additional Features
- **Food Capture Screen** - Placeholder for camera and AI integration
- **Bottom Navigation** - 5-tab navigation system with proper state management

### 🎨 Design System

#### Color Palette
- **Primary**: #007A78 (Teal)
- **Secondary**: #FF6B5A (Coral)
- **Background**: #F5F3EE (Warm Off-white)
- **Text**: #333333 (Dark) / #555555 (Medium)

#### Typography
- **Headings**: Semi-bold Roboto
- **Body Text**: Regular Roboto
- **Material 3 Typography Scale** implementation

#### Components
- **Rounded Corners**: 12-16px radius
- **Subtle Elevation**: Soft shadows
- **16px Grid Spacing**: Consistent layout
- **Outlined Icons**: Consistent stroke width

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── router/                   # Navigation configuration
│   ├── app_router.dart      # GoRouter setup
│   └── app_routes.dart      # Route constants
├── theme/                    # Theme system
│   ├── app_theme.dart       # Light/dark themes
│   ├── app_colors.dart      # Color palette
│   └── app_typography.dart  # Typography system
├── ui/
│   ├── screens/             # All screen implementations
│   │   ├── login_screen.dart
│   │   ├── register_screen.dart
│   │   ├── home_screen.dart
│   │   ├── food_capture_screen.dart
│   │   └── onboarding/      # Onboarding flow
│   │       ├── onboarding_step1_screen.dart
│   │       ├── onboarding_step2_screen.dart
│   │       ├── onboarding_step3_screen.dart
│   │       ├── onboarding_step4_screen.dart
│   │       ├── onboarding_step5_screen.dart
│   │       ├── onboarding_step6_screen.dart
│   │       └── onboarding_summary_screen.dart
│   └── widgets/             # Reusable components
│       ├── primary_button.dart
│       ├── labeled_text_field.dart
│       ├── segmented_control.dart
│       ├── select_card.dart
│       ├── summary_tile.dart
│       ├── weather_card.dart
│       ├── progress_indicator.dart
│       ├── calorie_progress_bar.dart
│       ├── meal_of_the_day_card.dart
│       └── capture_food_button.dart
```

## Getting Started

### Prerequisites
- Flutter SDK (>=3.10.0)
- Dart SDK (>=3.0.0)

### Installation

1. **Clone or download** this project
2. **Navigate** to the project directory:
   ```bash
   cd "bim app"
   ```

3. **Install dependencies**:
   ```bash
   flutter pub get
   ```

4. **Run the app**:
   ```bash
   flutter run
   ```

### Demo Credentials
For testing the login flow:
- **Email**: `test@bim.com`
- **Password**: `password123`

## Technical Details

### Dependencies
- `go_router: ^12.1.1` - Navigation and routing
- `flutter_svg: ^2.0.7` - SVG asset support
- `cupertino_icons: ^1.0.2` - iOS-style icons

### Navigation Flow
```
Register → Login → Onboarding (7 steps) → Home
     ↑_____________↓
```

### Key Features Implemented

#### Form Validation
- Real-time validation with error states
- Email format checking
- Password strength requirements
- Required field validation

#### Responsive Design
- Adaptive layouts for different screen sizes
- Safe area handling
- Keyboard-aware scrolling
- Text scaling constraints

#### Accessibility
- Semantic labels for screen readers
- Sufficient color contrast ratios
- Minimum tap target sizes (44dp)
- Keyboard navigation support

#### State Management
- Local state management with StatefulWidget
- Form controllers for input handling
- Navigation state preservation

## Future Enhancements

The UI is ready for backend integration. Key areas for extension:

### Backend Integration
- User authentication APIs
- Profile data persistence
- Weather API integration
- Location services

### Additional Features
- Meal planning dashboard
- Nutrition tracking
- Recipe recommendations
- Progress analytics
- Social features

### Performance Optimizations
- Image caching
- Lazy loading
- State management solutions (Bloc/Riverpod)
- API caching strategies

## Design Principles

This implementation follows:
- **Material Design 3** guidelines
- **Clean Architecture** folder structure
- **SOLID Principles** for maintainable code
- **Accessibility-first** approach
- **Mobile-first** responsive design

## License

This is a UI demonstration project for BIM (Body Intelligence & Meals).