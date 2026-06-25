/*
Consolidated Schema Migration (Option A)
Replaces conflicting migrations with unified, production-ready schema.
Uses the cleaner structure from seed_admin with proper table/column naming.
*/

-- Drop old conflicting tables if they exist (from partial migrations)
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS public.handle_new_user();
DROP TABLE IF EXISTS public.captions CASCADE;
DROP TABLE IF EXISTS public.practices CASCADE;
DROP TABLE IF EXISTS public.caption_drafts CASCADE;
DROP TABLE IF EXISTS public.practice_profiles CASCADE;
DROP TABLE IF EXISTS public.knowledge_bank CASCADE;
DROP TABLE IF EXISTS public.profiles CASCADE;
DROP TYPE IF EXISTS app_plan;

-- 1. Create Profile Table extending Supabase Auth Users
CREATE TABLE public.profiles (
    id UUID REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
    name TEXT NOT NULL,
    contact_number TEXT,
    email TEXT UNIQUE NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('admin', 'employer')),
    plan TEXT NOT NULL DEFAULT 'free' CHECK (plan IN ('free', '2999rs_plan', '4999rs_plan')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- 2. Create Application Workspace Entities
CREATE TABLE public.practice_profiles (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    employer_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL UNIQUE,
    practice_name TEXT NOT NULL,
    specialty TEXT NOT NULL,
    location TEXT NOT NULL,
    topics TEXT[] DEFAULT '{}'::TEXT[] NOT NULL,
    tone TEXT NOT NULL,
    voice_samples TEXT,
    postiz_api_key TEXT,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE TABLE public.knowledge_bank (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    employer_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    note_content TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

CREATE TABLE public.caption_drafts (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    employer_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    caption_text TEXT NOT NULL,
    image_url TEXT,
    status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'scheduled')),
    scheduled_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT TIMEZONE('utc'::text, NOW()) NOT NULL
);

-- 3. Enable Row Level Security (RLS) for Isolation
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.practice_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.knowledge_bank ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.caption_drafts ENABLE ROW LEVEL SECURITY;

-- 4. Standard RLS Access Control Rules
CREATE POLICY "Allow matching users to access profiles" ON public.profiles
    FOR ALL USING (auth.uid() = id OR (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'admin');

CREATE POLICY "Allow employers or admin control over practice data" ON public.practice_profiles
    FOR ALL USING (auth.uid() = employer_id OR (SELECT role FROM public.profiles WHERE id = auth.uid()) = 'admin');

CREATE POLICY "Allow employer notes isolation" ON public.knowledge_bank
    FOR ALL USING (auth.uid() = employer_id);

CREATE POLICY "Allow employer captions isolation" ON public.caption_drafts
    FOR ALL USING (auth.uid() = employer_id);

-- 5. Auto-Profile Hook Function for Supabase Authentication
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, name, email, role, plan)
  VALUES (
    new.id,
    COALESCE(new.raw_user_meta_data->>'name', 'Practice User'),
    new.email,
    COALESCE(new.raw_user_meta_data->>'role', 'employer'),
    'free'
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- 6. Note: Admin user should be created via Supabase Auth dashboard
-- The auth.users table and admin seeding should be managed through Supabase authentication
