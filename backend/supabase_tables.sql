-- Supabase Tables for BIM App
-- Run these in your Supabase SQL editor

-- Enable RLS (Row Level Security)
ALTER DATABASE postgres SET "app.jwt_secret" TO 'your-jwt-secret-here';

-- Diet Plans Table
CREATE TABLE IF NOT EXISTS public.diet_plans (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    name TEXT NOT NULL,
    description TEXT,
    plan_type TEXT NOT NULL, -- 'weight_loss', 'weight_gain', 'maintenance'
    goal TEXT NOT NULL,
    duration_days INTEGER NOT NULL,
    target_calories INTEGER NOT NULL,
    macro_targets JSONB DEFAULT '{}',
    daily_plans JSONB DEFAULT '[]',
    status TEXT DEFAULT 'active', -- 'active', 'completed', 'draft'
    is_favorite BOOLEAN DEFAULT FALSE,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- RLS Policies for diet_plans
ALTER TABLE public.diet_plans ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own diet plans" ON public.diet_plans
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own diet plans" ON public.diet_plans
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own diet plans" ON public.diet_plans
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own diet plans" ON public.diet_plans
    FOR DELETE USING (auth.uid() = user_id);

-- Indexes for performance
CREATE INDEX idx_diet_plans_user_id ON public.diet_plans(user_id);
CREATE INDEX idx_diet_plans_status ON public.diet_plans(status);
CREATE INDEX idx_diet_plans_created_at ON public.diet_plans(created_at DESC);

-- Update trigger for updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_diet_plans_updated_at BEFORE UPDATE
    ON public.diet_plans FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- User Profiles Table (extends auth.users)
CREATE TABLE IF NOT EXISTS public.user_profiles (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    full_name TEXT,
    avatar_url TEXT,
    phone TEXT,
    date_of_birth DATE,
    height_cm INTEGER,
    current_weight_kg DECIMAL,
    target_weight_kg DECIMAL,
    activity_level TEXT, -- 'sedentary', 'light', 'moderate', 'active', 'very_active'
    dietary_preferences TEXT[], -- ['vegetarian', 'vegan', 'gluten_free', etc.]
    allergies TEXT[],
    health_conditions TEXT[],
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- RLS for user_profiles
ALTER TABLE public.user_profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view own profile" ON public.user_profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON public.user_profiles
    FOR ALL USING (auth.uid() = id);

-- Trigger for user_profiles updated_at
CREATE TRIGGER update_user_profiles_updated_at BEFORE UPDATE
    ON public.user_profiles FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Food Items Table (if you want to store food data in Supabase)
CREATE TABLE IF NOT EXISTS public.food_items (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name TEXT NOT NULL,
    brand TEXT,
    category TEXT,
    nutrition_per_100g JSONB DEFAULT '{}',
    serving_sizes JSONB DEFAULT '[]',
    verified BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes for food_items
CREATE INDEX idx_food_items_name ON public.food_items(name);
CREATE INDEX idx_food_items_category ON public.food_items(category);
CREATE INDEX idx_food_items_verified ON public.food_items(verified);

-- Make food_items readable by authenticated users
ALTER TABLE public.food_items ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Authenticated users can view food items" ON public.food_items
    FOR SELECT USING (auth.role() = 'authenticated');

-- Insert some sample data
INSERT INTO public.food_items (name, category, nutrition_per_100g, verified) VALUES
('Apple', 'Fruits', '{"calories": 52, "carbs": 14, "protein": 0.3, "fat": 0.2}', TRUE),
('Rice', 'Grains', '{"calories": 130, "carbs": 28, "protein": 2.7, "fat": 0.3}', TRUE),
('Chicken Breast', 'Protein', '{"calories": 165, "carbs": 0, "protein": 31, "fat": 3.6}', TRUE);

-- Enable realtime for diet_plans (optional)
ALTER PUBLICATION supabase_realtime ADD TABLE public.diet_plans;
