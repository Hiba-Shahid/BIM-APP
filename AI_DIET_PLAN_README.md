# AI Diet Plan Generator Integration

## Overview
The app now includes an AI-powered diet plan generator that creates personalized meal plans based on user onboarding data. The system uses OpenAI GPT-4 or Anthropic Claude to generate comprehensive, location-aware diet plans.

## Features

### Personalized Diet Plans
- **7-day meal plans** with 3 meals and 2 snacks per day
- **Calorie-based** calculations using TDEE (Total Daily Energy Expenditure)
- **Location-aware** recommendations based on user's country, province, city, and region
- **Medical conditions** considered (diabetes, hypertension, allergies, etc.)
- **Dietary preferences** respected (vegetarian, vegan, keto, etc.)
- **Macro tracking** with protein, carbs, and fats breakdown
- **Weather considerations** for seasonal food recommendations

### User Data Integrated
The AI model receives:
1. **Personal Info**
   - Name, age (calculated from DOB), height, weight
   - BMI and daily calorie requirements (TDEE)

2. **Health Goals**
   - Weight loss, gain, maintenance, muscle building, fat loss, etc.
   - Target weight (if set)

3. **Activity Level**
   - Sedentary, Light, Moderate, Intense, or Athlete
   - Hours of daily activity

4. **Diet Preferences**
   - Regular, Vegetarian, Vegan, Keto, Paleo, Mediterranean, Low Carb, Gluten Free

5. **Location**
   - Country, Province/State, City, Region/Neighborhood
   - Used for local food recommendations

6. **Medical Information**
   - Current medical conditions
   - Past medical history
   - Allergies (nuts, dairy, gluten, eggs, etc.)

7. **Activity & Lifestyle**
   - Daily activity hours
   - Activity level classification

## Setup Instructions

### 1. Choose an AI Provider

#### Option A: OpenAI (GPT-4)
1. Sign up at https://platform.openai.com
2. Create an API key at https://platform.openai.com/account/api-keys
3. Set your API key in the code

#### Option B: Anthropic Claude
1. Sign up at https://console.anthropic.com
2. Create an API key
3. Set your API key in the code

### 2. Configure API Keys

In **lib/services/ai_diet_plan_service.dart**:

```dart
// For OpenAI
_aiService.setOpenAIApiKey('your-openai-api-key');

// For Claude
_aiService.setClaudeApiKey('your-claude-api-key');
```

**Important:** In production, store API keys securely using:
- `flutter_secure_storage` for storing keys securely
- Environment variables during build
- Secure backend endpoint that proxies API calls

### 3. Update Dependencies (if needed)

The app uses the `http` package which is already included in `pubspec.yaml`.

## Flow

1. **User completes onboarding** (Steps 1-6 + Medical)
2. **User reviews summary** and clicks "Confirm & Finish"
3. **Profile is saved** locally
4. **AI Diet Plan screen opens** with loading state
5. **AI generates personalized plan** based on all collected data
6. **Plan displays** in an interactive chat interface
7. **User can ask questions** about their diet plan (requires chat API integration)

## API Response Format

### OpenAI Response
```json
{
  "choices": [
    {
      "message": {
        "content": "Your personalized 7-day meal plan..."
      }
    }
  ]
}
```

### Claude Response
```json
{
  "content": [
    {
      "text": "Your personalized 7-day meal plan..."
    }
  ]
}
```

## Cost Estimation

### OpenAI GPT-4
- Input: ~$0.03 per 1K tokens
- Output: ~$0.06 per 1K tokens
- Average diet plan: 2,000-3,000 tokens = ~$0.15-0.20 per user

### Anthropic Claude
- Similar pricing structure
- Check https://www.anthropic.com/pricing for current rates

## Example Prompt

The system generates a detailed prompt that includes:
```
You are an expert nutritionist and diet planner. Create a personalized, 
comprehensive diet plan for the following user:

**USER PROFILE:**
- Name: John Doe
- Age: 28
- Height: 180 cm
- Weight: 75 kg
- BMI: 23.1
- Daily TDEE (estimated): 2,400 calories

**HEALTH INFORMATION:**
- Diet Type Preference: Regular
- Health Goal: Weight Loss
- Target Weight: 70 kg
- Activity Level: Moderate
- Medical Conditions: None
- Allergies: None
- Past Medical History: None

**LOCATION & WEATHER FACTORS:**
- Country: Pakistan
- Province/State: Sindh
- City: Karachi
- Region/Neighborhood: DHA

**REQUIREMENTS:**
1. Create a 7-day meal plan with 3 meals per day and 2 snacks
2. Adjust calorie intake based on the TDEE and health goal
3. Respect all dietary preferences, allergies, and medical conditions
4. Consider local and seasonal foods available in Karachi, Sindh
5. Include macronutrient breakdown (proteins, carbs, fats)
...
```

## Chat Interface

The AI Diet Plan screen includes:
- **Message display area** showing the generated plan
- **Chat history** of all interactions
- **Input field** for user questions
- **Send button** to ask follow-up questions

Current implementation shows placeholder responses. To enable full chat:
1. Use OpenAI's chat completion API in a loop
2. Maintain conversation history
3. Send previous messages as context

## Error Handling

If no API key is configured:
```
No AI API key configured. Please set OpenAI or Claude API key.
```

If API call fails:
```
Error generating diet plan: [specific error message]
```

User can retry by tapping the "Retry" button.

## Future Enhancements

1. **Chat follow-ups** - Allow users to ask questions about their plan
2. **Recipe details** - Include preparation videos/images
3. **Shopping list** - Auto-generate organized shopping lists
4. **Weekly adjustments** - Modify plans based on feedback
5. **Nutrition tracking** - Log meals and track macros
6. **Local restaurant integration** - Suggest nearby restaurants
7. **Budget optimization** - Adjust plans to fit grocery budget
8. **Preference refinement** - Learn from user interactions

## Files Modified/Created

### New Files
- `lib/services/ai_diet_plan_service.dart` - AI integration service
- `lib/ui/screens/ai_diet_plan_screen.dart` - Diet plan display screen

### Modified Files
- `lib/router/app_routes.dart` - Added aiDietPlan route
- `lib/router/app_router.dart` - Registered AI diet plan route
- `lib/ui/screens/onboarding/onboarding_summary_screen.dart` - Integrated with AI flow

## Troubleshooting

### API Key Not Working
- Verify key is correct from provider dashboard
- Check API usage limits haven't been exceeded
- Ensure key has necessary permissions

### Timeout Errors
- Increase timeout duration in http requests
- Check internet connection
- Try with shorter prompt if API is slow

### Poor Quality Plans
- Ensure all user data is filled in onboarding
- Verify location info is accurate
- Check that medical conditions are properly selected
- Consider adjusting prompt instructions

## Testing

To test without real API key:
```dart
// Mock response in debug mode
const mockDietPlan = '''
## YOUR 7-DAY MEAL PLAN
...
''';
```

## Support & Questions

For issues or questions about the AI integration, check:
1. API provider documentation
2. Error messages in debug console
3. Network requests in DevTools
