CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TYPE complaint_status AS ENUM ('submitted','awaiting_review','verified','assigned','in_progress','resolved','closed','rejected','duplicate','awaiting_information','reopened');
CREATE TYPE booking_status AS ENUM ('requested','accepted','rejected','scheduled','in_progress','completed','cancelled');

CREATE TABLE users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  username text UNIQUE NOT NULL,
  email text UNIQUE,
  mobile text UNIQUE,
  password_hash text NOT NULL,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE TABLE profiles (
  user_id uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  full_name text NOT NULL,
  bio text,
  locality text NOT NULL,
  language text NOT NULL DEFAULT 'ta',
  avatar_key text
);
CREATE TABLE roles (id smallserial PRIMARY KEY, code text UNIQUE NOT NULL, badge_colour text, is_privileged boolean NOT NULL DEFAULT false);
CREATE TABLE user_roles (user_id uuid REFERENCES users(id) ON DELETE CASCADE, role_id smallint REFERENCES roles(id), approved_at timestamptz, PRIMARY KEY(user_id, role_id));
CREATE TABLE verification_requests (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid NOT NULL REFERENCES users(id), role_id smallint NOT NULL REFERENCES roles(id), status text NOT NULL DEFAULT 'submitted', reviewed_by uuid REFERENCES users(id), reviewed_at timestamptz, created_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE departments (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name text UNIQUE NOT NULL, locality text, official_integration boolean NOT NULL DEFAULT false);
CREATE TABLE posts (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), author_id uuid NOT NULL REFERENCES users(id), category text NOT NULL, body text NOT NULL, location geography(Point,4326), official_source text, created_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE comments (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), post_id uuid NOT NULL REFERENCES posts(id) ON DELETE CASCADE, author_id uuid NOT NULL REFERENCES users(id), parent_id uuid REFERENCES comments(id), body text NOT NULL, created_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE follows (follower_id uuid REFERENCES users(id) ON DELETE CASCADE, followed_id uuid REFERENCES users(id) ON DELETE CASCADE, created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(follower_id, followed_id), CHECK(follower_id <> followed_id));
CREATE TABLE complaints (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), reference text UNIQUE NOT NULL, reporter_id uuid NOT NULL REFERENCES users(id), title text NOT NULL, category text NOT NULL, description text NOT NULL, locality text NOT NULL, location geography(Point,4326), status complaint_status NOT NULL DEFAULT 'submitted', department_id uuid REFERENCES departments(id), officially_acknowledged_at timestamptz, created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX complaints_location_gix ON complaints USING gist(location);
CREATE INDEX complaints_queue_idx ON complaints(status, created_at DESC);
CREATE TABLE complaint_history (id bigserial PRIMARY KEY, complaint_id uuid NOT NULL REFERENCES complaints(id) ON DELETE CASCADE, from_status complaint_status, to_status complaint_status NOT NULL, actor_id uuid NOT NULL REFERENCES users(id), public_note text, internal_note text, created_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE service_providers (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid UNIQUE NOT NULL REFERENCES users(id), service_area geography(MultiPolygon,4326), rating numeric(2,1) NOT NULL DEFAULT 0, jobs_completed integer NOT NULL DEFAULT 0);
CREATE TABLE service_listings (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), provider_id uuid NOT NULL REFERENCES service_providers(id), category text NOT NULL, title text NOT NULL, starting_price numeric(10,2), is_active boolean NOT NULL DEFAULT true);
CREATE TABLE bookings (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), customer_id uuid NOT NULL REFERENCES users(id), listing_id uuid NOT NULL REFERENCES service_listings(id), status booking_status NOT NULL DEFAULT 'requested', description text NOT NULL, scheduled_at timestamptz, created_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE places (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name text NOT NULL, category text NOT NULL, locality text NOT NULL, location geography(Point,4326) NOT NULL, opening_hours jsonb, official_url text);
CREATE INDEX places_location_gix ON places USING gist(location);
CREATE TABLE audit_logs (id bigserial PRIMARY KEY, actor_id uuid REFERENCES users(id), action text NOT NULL, object_type text NOT NULL, object_id text, reason text, request_id text, occurred_at timestamptz NOT NULL DEFAULT now(), metadata jsonb NOT NULL DEFAULT '{}');

INSERT INTO roles(code,badge_colour,is_privileged) VALUES
('citizen',NULL,false),('official','blue',true),('civic_reporter','green',false),('service_provider','brown',false),('representative','yellow',false),('creator','orange',false),('organization','purple',false),('business','cyan',false),('professional','grey',false),('government_employee','teal',false);
