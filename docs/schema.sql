-- WARNING: This schema is for context only and is not meant to be run.
-- Table order and constraints may not be valid for execution.

CREATE TABLE public.clothing_items (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  image_url text NOT NULL,
  type text NOT NULL,
  color text NOT NULL,
  material text NOT NULL,
  season USER-DEFINED NOT NULL,
  ai_attributes jsonb NOT NULL CHECK (((ai_attributes ->> 'confidence_score'::text)::double precision) >= 0::double precision AND ((ai_attributes ->> 'confidence_score'::text)::double precision) <= 1::double precision),
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT clothing_items_pkey PRIMARY KEY (id),
  CONSTRAINT clothing_items_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id)
);
CREATE TABLE public.daily_outfits (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  outfit_date date NOT NULL,
  status text NOT NULL DEFAULT 'pending'::text CHECK (status = ANY (ARRAY['pending'::text, 'computing'::text, 'completed'::text, 'failed'::text])),
  outfits jsonb,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT daily_outfits_pkey PRIMARY KEY (id),
  CONSTRAINT daily_outfits_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id)
);
CREATE TABLE public.outfit_folders (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  name text NOT NULL,
  is_favorites boolean NOT NULL DEFAULT false,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT outfit_folders_pkey PRIMARY KEY (id),
  CONSTRAINT outfit_folders_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id)
);
CREATE TABLE public.outfits (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  occasion text NOT NULL,
  weather_context text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  image_url text,
  clothing_items jsonb DEFAULT '[]'::jsonb,
  title text,
  folder_id uuid,
  is_favorite boolean NOT NULL DEFAULT false,
  CONSTRAINT outfits_pkey PRIMARY KEY (id),
  CONSTRAINT outfits_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id),
  CONSTRAINT outfits_folder_id_fkey FOREIGN KEY (folder_id) REFERENCES public.outfit_folders(id)
);
CREATE TABLE public.profiles (
  id uuid NOT NULL,
  email text,
  display_name text,
  avatar_url text,
  preferences jsonb,
  CONSTRAINT profiles_pkey PRIMARY KEY (id),
  CONSTRAINT profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id)
);