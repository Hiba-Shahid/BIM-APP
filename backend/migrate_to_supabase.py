#!/usr/bin/env python3
"""
Firebase to Supabase Backend Migration Script

This script helps migrate your FastAPI backend from Firebase to Supabase:

1. Updates auth dependencies from Firebase to Supabase
2. Creates necessary environment configuration
3. Provides migration guidance

Usage:
    python migrate_to_supabase.py
"""

import os
import sys
import re
from pathlib import Path

def create_env_template():
    """Create .env template for Supabase configuration."""
    env_content = """# Supabase Configuration
SUPABASE_URL=https://your-project-ref.supabase.co
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key-here
SUPABASE_JWT_SECRET=your-jwt-secret-here

# Database Configuration (optional if using Supabase directly)
DATABASE_URL=postgresql://user:password@host:port/dbname

# Backend Configuration
BACKEND_URL=http://192.168.0.107:8000

# CORS Configuration
CORS_ORIGINS=http://localhost:3000,http://localhost:8080,http://127.0.0.1:8080

# Environment
ENVIRONMENT=development
DEBUG=True
"""
    
    env_file = Path('.env.example')
    with open(env_file, 'w') as f:
        f.write(env_content)
    
    print(f"✅ Created {env_file}")
    print("📝 Copy this to .env and fill in your actual Supabase values")

def update_auth_imports():
    """Update imports from Firebase auth to Supabase auth."""
    
    # Files to update
    files_to_update = [
        'routes/*.py',
        'services/*.py', 
        'utils/*.py',
        '*.py'
    ]
    
    # Replacement patterns
    replacements = [
        (r'from utils\.auth import verify_supabase_token', 'from utils.supabase_auth import verify_supabase_token'),
        (r'verify_supabase_token', 'verify_supabase_token'),
        (r'# Firebase removed - using Supabase', '# Firebase removed - using Supabase'),
        (r'# Firebase removed - using Supabase', '# Firebase removed - using Supabase'),
        (r'# Firebase import removed removed'),
    ]
    
    updated_files = []
    
    for pattern in files_to_update:
        for file_path in Path('.').glob(pattern):
            if file_path.is_file() and file_path.suffix == '.py':
                try:
                    with open(file_path, 'r') as f:
                        content = f.read()
                    
                    original_content = content
                    
                    # Apply replacements
                    for old_pattern, new_pattern in replacements:
                        content = re.sub(old_pattern, new_pattern, content)
                    
                    # Only write if changed
                    if content != original_content:
                        with open(file_path, 'w') as f:
                            f.write(content)
                        updated_files.append(str(file_path))
                
                except Exception as e:
                    print(f"❌ Error updating {file_path}: {e}")
    
    if updated_files:
        print(f"✅ Updated {len(updated_files)} files:")
        for file_path in updated_files:
            print(f"   - {file_path}")
    else:
        print("ℹ️  No files needed updating")

def create_supabase_tables_sql():
    """Create SQL for Supabase tables."""
    
    sql_content = """-- Supabase Tables for BIM App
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
"""
    
    sql_file = Path('supabase_tables.sql')
    with open(sql_file, 'w') as f:
        f.write(sql_content)
    
    print(f"✅ Created {sql_file}")
    print("📝 Run this SQL in your Supabase SQL editor to create tables")

def main():
    """Main migration function."""
    print("🔄 Firebase to Supabase Backend Migration")
    print("=" * 50)
    
    # Check if we're in the backend directory
    if not Path('requirements.txt').exists():
        print("❌ Please run this script from your backend directory")
        sys.exit(1)
    
    # Step 1: Create environment template
    print("\n1. Creating environment configuration...")
    create_env_template()
    
    # Step 2: Update auth imports
    print("\n2. Updating authentication imports...")
    update_auth_imports()
    
    # Step 3: Create Supabase tables SQL
    print("\n3. Creating Supabase tables SQL...")
    create_supabase_tables_sql()
    
    # Step 4: Instructions
    print("\n" + "=" * 50)
    print("🎉 Migration script completed!")
    print("\nNext steps:")
    print("1. Copy .env.example to .env and fill in your Supabase values")
    print("2. Run supabase_tables.sql in your Supabase SQL editor")
    print("3. Install new dependencies: pip install -r requirements.txt")
    print("4. Update your route imports to use verify_supabase_token")
    print("5. Test your endpoints with Supabase JWT tokens")
    print("\nSupabase setup:")
    print("- Create a new project at https://supabase.com")
    print("- Go to Settings > API to get your URL and keys")
    print("- Configure Google OAuth in Authentication > Providers")
    print("- Run the SQL script to create tables")

if __name__ == "__main__":
    main()