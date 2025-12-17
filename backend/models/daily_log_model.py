"""
Daily log model for tracking daily nutrition and health metrics.
"""
from datetime import datetime, date
from typing import Optional, List, Dict
from pydantic import BaseModel, Field, validator


class WaterIntakeModel(BaseModel):
    """Water intake tracking."""
    
    total_ml: float = Field(default=0, ge=0, description="Total water intake in milliliters")
    entries: List[Dict[str, float]] = Field(default_factory=list, description="Individual water entries with timestamps")


class ExerciseEntryModel(BaseModel):
    """Individual exercise session."""
    
    activity: str = Field(..., description="Type of exercise/activity")
    duration_minutes: int = Field(..., ge=1, description="Duration in minutes")
    calories_burned: Optional[float] = Field(None, ge=0, description="Estimated calories burned")
    intensity: Optional[str] = Field(None, description="Exercise intensity (low, moderate, high)")
    notes: Optional[str] = Field(None, description="Exercise notes")


class VitalSignsModel(BaseModel):
    """Health vital signs tracking."""
    
    weight_kg: Optional[float] = Field(None, gt=0, description="Weight in kilograms")
    body_fat_percentage: Optional[float] = Field(None, ge=0, le=100, description="Body fat percentage")
    muscle_mass_kg: Optional[float] = Field(None, ge=0, description="Muscle mass in kilograms")
    blood_pressure_systolic: Optional[int] = Field(None, ge=50, le=300, description="Systolic blood pressure")
    blood_pressure_diastolic: Optional[int] = Field(None, ge=30, le=200, description="Diastolic blood pressure")
    resting_heart_rate: Optional[int] = Field(None, ge=30, le=200, description="Resting heart rate")
    blood_glucose_mg_dl: Optional[float] = Field(None, ge=0, description="Blood glucose in mg/dL")


class MoodModel(BaseModel):
    """Mood and wellbeing tracking."""
    
    energy_level: Optional[int] = Field(None, ge=1, le=10, description="Energy level (1-10)")
    mood_score: Optional[int] = Field(None, ge=1, le=10, description="Overall mood (1-10)")
    stress_level: Optional[int] = Field(None, ge=1, le=10, description="Stress level (1-10)")
    sleep_quality: Optional[int] = Field(None, ge=1, le=10, description="Sleep quality (1-10)")
    sleep_hours: Optional[float] = Field(None, ge=0, le=24, description="Hours of sleep")
    notes: Optional[str] = Field(None, max_length=300, description="Mood and wellbeing notes")


class NutritionSummaryModel(BaseModel):
    """Daily nutrition summary."""
    
    total_calories: float = Field(default=0, ge=0, description="Total calories consumed")
    total_protein_g: float = Field(default=0, ge=0, description="Total protein in grams")
    total_carbs_g: float = Field(default=0, ge=0, description="Total carbohydrates in grams")
    total_fat_g: float = Field(default=0, ge=0, description="Total fat in grams")
    total_fiber_g: float = Field(default=0, ge=0, description="Total fiber in grams")
    total_sodium_mg: float = Field(default=0, ge=0, description="Total sodium in milligrams")
    total_sugar_g: float = Field(default=0, ge=0, description="Total sugar in grams")
    
    # Targets vs actual
    calorie_target: Optional[float] = Field(None, description="Daily calorie target")
    protein_target_g: Optional[float] = Field(None, description="Daily protein target")
    carb_target_g: Optional[float] = Field(None, description="Daily carbohydrate target")
    fat_target_g: Optional[float] = Field(None, description="Daily fat target")
    
    # Progress percentages
    calorie_progress_pct: Optional[float] = Field(None, ge=0, description="Calorie target progress percentage")
    protein_progress_pct: Optional[float] = Field(None, ge=0, description="Protein target progress percentage")
    carb_progress_pct: Optional[float] = Field(None, ge=0, description="Carb target progress percentage")
    fat_progress_pct: Optional[float] = Field(None, ge=0, description="Fat target progress percentage")


class DailyLogModel(BaseModel):
    """Complete daily log entry."""
    
    log_id: str = Field(..., description="Unique daily log identifier")
    user_id: str = Field(..., description="User this log belongs to")
    log_date: date = Field(..., description="Date of the log")
    
    # Core tracking data
    nutrition_summary: NutritionSummaryModel = Field(..., description="Daily nutrition summary")
    water_intake: WaterIntakeModel = Field(default_factory=WaterIntakeModel, description="Water intake tracking")
    exercise_sessions: List[ExerciseEntryModel] = Field(default_factory=list, description="Exercise sessions")
    vital_signs: VitalSignsModel = Field(default_factory=VitalSignsModel, description="Health measurements")
    mood_wellbeing: MoodModel = Field(default_factory=MoodModel, description="Mood and wellbeing")
    
    # Meal tracking
    meal_ids: List[str] = Field(default_factory=list, description="IDs of meals logged today")
    meal_count: int = Field(default=0, ge=0, description="Number of meals logged")
    
    # Goals and achievements
    daily_goals_met: List[str] = Field(default_factory=list, description="Goals achieved today")
    streaks: Dict[str, int] = Field(default_factory=dict, description="Current streaks (e.g., {'water_goal': 5})")
    
    # Additional tracking
    supplements_taken: List[str] = Field(default_factory=list, description="Supplements taken today")
    symptoms: List[str] = Field(default_factory=list, description="Any symptoms or issues")
    
    # Progress photos
    progress_photo_urls: List[str] = Field(default_factory=list, description="Progress photo URLs")
    
    # Notes and reflections
    daily_notes: Optional[str] = Field(None, max_length=500, description="General daily notes")
    wins: Optional[str] = Field(None, max_length=200, description="Daily wins and achievements")
    challenges: Optional[str] = Field(None, max_length=200, description="Daily challenges faced")
    
    # Weather context (for correlation analysis)
    weather_data: Optional[Dict] = Field(None, description="Weather data for the day")
    
    # Compliance and scores
    diet_plan_adherence: Optional[float] = Field(None, ge=0, le=100, description="Diet plan adherence percentage")
    overall_health_score: Optional[float] = Field(None, ge=0, le=100, description="Calculated health score")
    
    # Timestamps
    created_at: datetime = Field(default_factory=datetime.utcnow, description="Log creation timestamp")
    updated_at: datetime = Field(default_factory=datetime.utcnow, description="Last update timestamp")
    last_meal_time: Optional[datetime] = Field(None, description="Time of last meal logged")


class DailyLogCreateModel(BaseModel):
    """Model for creating daily logs."""
    
    user_id: str
    log_date: date
    nutrition_summary: Optional[NutritionSummaryModel] = None


class DailyLogUpdateModel(BaseModel):
    """Model for updating daily logs."""
    
    nutrition_summary: Optional[NutritionSummaryModel] = None
    water_intake: Optional[WaterIntakeModel] = None
    exercise_sessions: Optional[List[ExerciseEntryModel]] = None
    vital_signs: Optional[VitalSignsModel] = None
    mood_wellbeing: Optional[MoodModel] = None
    meal_ids: Optional[List[str]] = None
    supplements_taken: Optional[List[str]] = None
    symptoms: Optional[List[str]] = None
    progress_photo_urls: Optional[List[str]] = None
    daily_notes: Optional[str] = None
    wins: Optional[str] = None
    challenges: Optional[str] = None
    weather_data: Optional[Dict] = None
    updated_at: datetime = Field(default_factory=datetime.utcnow)


class DailyLogSummaryModel(BaseModel):
    """Summary model for daily log lists."""
    
    log_id: str
    log_date: date
    total_calories: float
    meal_count: int
    exercise_sessions_count: int
    goals_met_count: int
    overall_health_score: Optional[float]
    created_at: datetime


class WeeklyProgressModel(BaseModel):
    """Weekly progress summary."""
    
    user_id: str
    week_start_date: date
    week_end_date: date
    
    # Averages for the week
    avg_calories: float
    avg_protein_g: float
    avg_exercise_minutes: int
    avg_water_ml: float
    avg_weight_kg: Optional[float]
    avg_mood_score: Optional[float]
    avg_energy_level: Optional[float]
    avg_sleep_hours: Optional[float]
    
    # Week totals
    total_exercise_sessions: int
    total_goals_met: int
    days_logged: int
    
    # Progress indicators
    weight_change_kg: Optional[float]
    calorie_deficit_surplus: float
    adherence_percentage: float
    
    # Week notes
    week_highlights: List[str] = Field(default_factory=list)
    areas_for_improvement: List[str] = Field(default_factory=list)