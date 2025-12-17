# AI-Powered Food Image Recognition System

## Overview

This system provides AI-powered food recognition from images with automatic nutritional information retrieval. Users can upload photos of their meals, and the system will:

1. **Identify the food items** using Google Cloud Vision API
2. **Retrieve nutritional information** from the Nutritionix API
3. **Store images** in Firebase Storage with optimization
4. **Track meal history** and nutrition data in Firestore
5. **Allow corrections** to improve ML accuracy over time

## Features

### Core Functionality
- ✅ **Image Upload**: Multi-format support (JPG, JPEG, PNG) up to 10MB
- ✅ **Automatic Compression**: Images over 2MB are compressed automatically
- ✅ **Thumbnail Generation**: 300x300px thumbnails for fast loading
- ✅ **ML Food Recognition**: Google Cloud Vision API with confidence scoring
- ✅ **Nutrition Lookup**: Comprehensive nutrition data from Nutritionix
- ✅ **User Corrections**: Learn from user feedback to improve accuracy
- ✅ **Meal Tracking**: History with filtering by meal type and date
- ✅ **Statistics**: Track calories, meal distribution, and success rates

### Technical Features
- Async processing with background tasks
- Proper error handling and validation
- Image quality verification
- Multi-food detection support
- Caching for common foods
- ML training data collection

## Architecture

```
User Upload Image
       ↓
Firebase Storage (original, processed, thumbnail)
       ↓
Firestore Database Entry
       ↓
Background Analysis Task
       ├─→ Google Vision API (food recognition)
       └─→ Nutritionix API (nutrition data)
       ↓
Update Database with Results
       ↓
User Retrieves Analysis
```

## API Endpoints

### 1. Upload Food Image
```http
POST /api/v1/image/upload
Content-Type: multipart/form-data

Body:
- image: File (required)
- meal_type: string (optional) - breakfast/lunch/dinner/snack
- meal_timestamp: string (optional) - ISO 8601 format

Response:
{
  "image_id": "img_123abc",
  "upload_url": "https://storage.googleapis.com/...",
  "thumbnail_url": "https://storage.googleapis.com/.../thumb",
  "analysis_status": "analyzing",
  "estimated_time": "2-5 seconds"
}
```

### 2. Get Analysis Results
```http
GET /api/v1/image/analyze/{image_id}

Response:
{
  "image_id": "img_123abc",
  "detected_food": {
    "name": "Grilled Chicken Breast",
    "confidence": 0.92,
    "alternatives": ["Chicken", "Poultry", "Meat"]
  },
  "nutrition": {
    "serving_size": "100g",
    "calories": 165,
    "protein": 31.0,
    "carbs": 0.0,
    "fats": 3.6,
    "fiber": 0.0
  },
  "can_correct": true,
  "analyzed_at": "2025-11-20T10:30:00Z",
  "status": "completed"
}
```

### 3. Correct Food Identification
```http
POST /api/v1/image/correct/{image_id}
Content-Type: application/json

Body:
{
  "correct_food_name": "Burger"
}

Response:
{
  "status": "success",
  "message": "Food identification corrected successfully",
  "data": {
    "corrected_food": "Burger",
    "nutrition": { ... }
  }
}
```

### 4. Get Image History
```http
GET /api/v1/image/history?limit=20&offset=0&meal_type=lunch

Response:
{
  "status": "success",
  "data": {
    "images": [
      {
        "image_id": "img_123abc",
        "thumbnail_url": "...",
        "uploaded_at": "2025-11-20T10:30:00Z",
        "meal_type": "lunch",
        "status": "completed",
        "detected_food": "Grilled Chicken Breast",
        "calories": 165
      }
    ],
    "count": 20
  }
}
```

### 5. Delete Image
```http
DELETE /api/v1/image/{image_id}

Response:
{
  "status": "success",
  "message": "Image deleted successfully",
  "image_id": "img_123abc"
}
```

### 6. Get User Statistics
```http
GET /api/v1/image/stats

Response:
{
  "status": "success",
  "data": {
    "total_images": 150,
    "successful_analyses": 142,
    "total_calories_tracked": 75000.50,
    "meal_type_distribution": {
      "breakfast": 40,
      "lunch": 45,
      "dinner": 50,
      "snack": 15
    },
    "success_rate": 94.67
  }
}
```

## Database Structure

### food_images Collection
```javascript
{
  image_id: "img_123abc",
  user_id: "user_456def",
  storage_path: "food_images/processed/user_456def/20251120_123456_abc.jpg",
  public_url: "https://storage.googleapis.com/...",
  thumbnail_url: "https://storage.googleapis.com/.../thumb",
  
  // Metadata
  uploaded_at: Timestamp,
  file_size: 2048000,
  file_format: "jpg",
  dimensions: { width: 1920, height: 1080 },
  
  // Status
  status: "completed", // uploaded, analyzing, completed, failed
  
  // Meal context
  meal_type: "lunch",
  meal_timestamp: Timestamp,
  
  // ML Analysis
  ml_analysis: {
    detected_foods: [
      { name: "Grilled Chicken", confidence: 0.92 }
    ],
    primary_food: "Grilled Chicken Breast",
    confidence_score: 0.92,
    labels: ["chicken", "grilled", "meat"],
    analyzed_at: Timestamp
  },
  
  // Nutrition
  nutrition_data: {
    food_name: "Grilled Chicken Breast",
    serving_size: "100g",
    calories: 165,
    protein: 31.0,
    carbs: 0.0,
    fats: 3.6
  },
  
  // User correction
  user_correction: {
    corrected_food_name: "Burger",
    corrected_at: Timestamp,
    original_prediction: "Sandwich"
  }
}
```

### ml_training_data Collection
```javascript
{
  training_id: "train_789ghi",
  image_id: "img_123abc",
  user_id: "user_456def",
  predicted_food: "Sandwich",
  actual_food: "Burger",
  confidence_score: 0.78,
  created_at: Timestamp
}
```

## Setup Instructions

### 1. Install Dependencies
```bash
cd backend
pip install -r requirements.txt
```

### 2. Configure Environment Variables

Copy `.env.example` to `.env` and fill in your credentials:

```bash
cp .env.example .env
nano .env
```

Required credentials:
- Firebase Project ID and Storage Bucket
- Firebase Service Account Key
- Google Cloud Vision API (enabled via Firebase Console)
- Nutritionix App ID and API Key

### 3. Enable APIs

#### Firebase Storage
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project
3. Navigate to Storage → Get Started
4. Set up security rules (see below)

#### Google Cloud Vision API
1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Select your Firebase project
3. Enable Cloud Vision API
4. API will use existing Firebase credentials

#### Nutritionix API
1. Sign up at [Nutritionix Business API](https://www.nutritionix.com/business/api)
2. Get your App ID and API Key
3. Free tier: 5000 requests/month

### 4. Firebase Storage Security Rules

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    // Food images - user can only access their own
    match /food_images/{folder}/{userId}/{imageId} {
      allow read: if request.auth != null;
      allow write: if request.auth != null && request.auth.uid == userId;
      allow delete: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

### 5. Firestore Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Food images - user can only access their own
    match /food_images/{imageId} {
      allow read: if request.auth != null && request.auth.uid == resource.data.user_id;
      allow write: if request.auth != null && request.auth.uid == request.resource.data.user_id;
      allow delete: if request.auth != null && request.auth.uid == resource.data.user_id;
    }
    
    // ML training data - read-only for users
    match /ml_training_data/{trainingId} {
      allow read: if request.auth != null;
      allow write: if false; // Only backend can write
    }
  }
}
```

## Usage Examples

### Python Client Example
```python
import httpx
from pathlib import Path

async def upload_food_image():
    # Read image file
    image_path = Path("meal.jpg")
    
    async with httpx.AsyncClient() as client:
        # Upload image
        with open(image_path, "rb") as f:
            response = await client.post(
                "http://localhost:8000/api/v1/image/upload",
                files={"image": f},
                data={
                    "meal_type": "lunch",
                    "meal_timestamp": "2025-11-20T12:00:00Z"
                },
                headers={"Authorization": "Bearer YOUR_JWT_TOKEN"}
            )
        
        result = response.json()
        image_id = result["image_id"]
        
        # Wait for analysis (or poll)
        await asyncio.sleep(3)
        
        # Get analysis results
        analysis = await client.get(
            f"http://localhost:8000/api/v1/image/analyze/{image_id}",
            headers={"Authorization": "Bearer YOUR_JWT_TOKEN"}
        )
        
        print(analysis.json())
```

### Flutter/Dart Example
```dart
import 'package:http/http.dart' as http;
import 'dart:io';

Future<void> uploadFoodImage(File imageFile) async {
  var request = http.MultipartRequest(
    'POST',
    Uri.parse('http://localhost:8000/api/v1/image/upload'),
  );
  
  request.headers['Authorization'] = 'Bearer YOUR_JWT_TOKEN';
  request.files.add(await http.MultipartFile.fromPath('image', imageFile.path));
  request.fields['meal_type'] = 'lunch';
  
  var response = await request.send();
  var responseData = await response.stream.bytesToString();
  
  print(responseData);
}
```

## Error Handling

### Common Errors

| Status Code | Error | Cause | Solution |
|-------------|-------|-------|----------|
| 400 | Invalid file format | Unsupported image type | Use JPG, JPEG, or PNG |
| 413 | File too large | Image exceeds 10MB | Compress image before upload |
| 404 | Image not found | Invalid image_id | Check image_id is correct |
| 500 | ML API error | Vision API failure | Retry or check API quota |
| 502 | Nutrition API error | Nutritionix API failure | Retry or check API quota |

### Retry Strategy
- ML analysis failures: Automatic retry with exponential backoff
- Network errors: Client should retry after 2-5 seconds
- API rate limits: Queue requests and process when quota resets

## Performance Optimization

### Image Processing
- Images > 2MB are automatically compressed
- Thumbnails (300x300) generated for list views
- Original images stored for ML training

### API Caching
- Common food nutrition data cached in Firestore
- Vision API results cached for identical images
- Cache TTL: 24 hours for nutrition, 7 days for images

### Background Processing
- ML analysis runs asynchronously
- Client polls for results or uses webhooks
- No blocking on upload

## ML Improvement System

### User Corrections
When users correct food identification:
1. Store correction in `ml_training_data` collection
2. Re-fetch accurate nutrition data
3. Build custom food mappings over time
4. Track accuracy metrics

### Accuracy Metrics
- Overall success rate: % of images not requiring correction
- Per-food accuracy: Which foods are most often misidentified
- Confidence correlation: How confidence relates to accuracy

## API Rate Limits

### Google Cloud Vision API
- Free tier: 1000 requests/month
- Paid tier: $1.50 per 1000 requests
- Rate limit: 1800 requests/minute

### Nutritionix API
- Free tier: 5000 requests/month
- Rate limit: 5 requests/second

### Recommendations
- Cache common foods to reduce API calls
- Implement request queuing for high traffic
- Monitor usage in API dashboards

## Troubleshooting

### Image Upload Fails
- Check Firebase Storage is enabled
- Verify storage bucket name in .env
- Check service account has Storage Admin role

### Food Recognition Fails
- Ensure Cloud Vision API is enabled
- Check GOOGLE_APPLICATION_CREDENTIALS path
- Verify service account permissions

### Nutrition Lookup Fails
- Verify Nutritionix credentials
- Check API quota usage
- Try with common food name

## Security Considerations

### Image Access Control
- Users can only access their own images
- Public URLs expire after 7 days (configurable)
- Implement JWT token validation

### API Key Protection
- Never expose API keys in client code
- All ML API calls from backend only
- Rotate keys periodically

### Data Privacy
- Users can delete their images anytime
- Auto-delete images after 30 days (configurable)
- Comply with GDPR/privacy regulations

## Future Enhancements

- [ ] Multi-food detection in single image
- [ ] Portion size estimation
- [ ] Real-time analysis streaming
- [ ] Custom ML model training
- [ ] Barcode scanning integration
- [ ] Recipe suggestions based on ingredients
- [ ] Meal planning integration
- [ ] Social sharing features
- [ ] Voice-based food logging

## Support

For issues or questions:
1. Check the logs in `LOG_LEVEL=DEBUG` mode
2. Review Firebase Console for errors
3. Check API quota usage
4. Contact support with image_id and error details
