-- WARNING: This schema is for context only and is not meant to be run.
-- Table order and constraints may not be valid for execution.

CREATE TABLE public.profiles (
  id uuid NOT NULL,
  name text NOT NULL,
  contact_number text,
  email text NOT NULL UNIQUE,
  role text NOT NULL CHECK (role = ANY (ARRAY['admin'::text, 'employer'::text])),
  plan text NOT NULL DEFAULT 'free'::text CHECK (plan = ANY (ARRAY['free'::text, '2999rs_plan'::text, '4999rs_plan'::text])),
  created_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  updated_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  CONSTRAINT profiles_pkey PRIMARY KEY (id),
  CONSTRAINT profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id)
);
CREATE TABLE public.practice_profiles (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  employer_id uuid NOT NULL UNIQUE,
  practice_name text NOT NULL,
  specialty text NOT NULL,
  location text NOT NULL,
  topics ARRAY NOT NULL DEFAULT '{}'::text[],
  tone text NOT NULL,
  voice_samples text,
  postiz_api_key text,
  updated_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  CONSTRAINT practice_profiles_pkey PRIMARY KEY (id),
  CONSTRAINT practice_profiles_employer_id_fkey FOREIGN KEY (employer_id) REFERENCES public.profiles(id)
);
CREATE TABLE public.knowledge_bank (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  employer_id uuid NOT NULL,
  note_content text NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  CONSTRAINT knowledge_bank_pkey PRIMARY KEY (id),
  CONSTRAINT knowledge_bank_employer_id_fkey FOREIGN KEY (employer_id) REFERENCES public.profiles(id)
);
CREATE TABLE public.caption_drafts (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  employer_id uuid NOT NULL,
  caption_text text NOT NULL,
  image_url text,
  status text NOT NULL DEFAULT 'draft'::text CHECK (status = ANY (ARRAY['draft'::text, 'scheduled'::text])),
  scheduled_at timestamp with time zone,
  created_at timestamp with time zone NOT NULL DEFAULT timezone('utc'::text, now()),
  CONSTRAINT caption_drafts_pkey PRIMARY KEY (id),
  CONSTRAINT caption_drafts_employer_id_fkey FOREIGN KEY (employer_id) REFERENCES public.profiles(id)
);