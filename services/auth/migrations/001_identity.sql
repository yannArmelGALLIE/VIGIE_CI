-- Schéma identity : districts, localities, syndromes, users, vue user_access (DATABASE_SCHEMA.md §2).
-- Appliqué par `npm run migrate` (scripts/migrate.js), dans une transaction.

CREATE TABLE identity.districts (
  id         UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name       VARCHAR(150) NOT NULL UNIQUE,
  is_active  BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE identity.localities (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  district_id  UUID NOT NULL REFERENCES identity.districts (id) ON DELETE RESTRICT,
  name         VARCHAR(150) NOT NULL,
  latitude     DOUBLE PRECISION NULL CHECK (latitude IS NULL OR (latitude >= -90 AND latitude <= 90)),
  longitude    DOUBLE PRECISION NULL CHECK (longitude IS NULL OR (longitude >= -180 AND longitude <= 180)),
  is_active    BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT uq_localities_district_name UNIQUE (district_id, name)
);

CREATE TABLE identity.syndromes (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code         VARCHAR(50) NOT NULL UNIQUE,
  name         VARCHAR(150) NOT NULL,
  description  TEXT NULL,
  is_active    BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE identity.users (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  username       VARCHAR(100) NOT NULL UNIQUE,
  full_name      VARCHAR(150) NOT NULL,
  password_hash  TEXT NOT NULL,
  role           VARCHAR(20) NOT NULL CHECK (role IN ('asc', 'supervisor', 'admin')),
  district_id    UUID NULL REFERENCES identity.districts (id) ON DELETE RESTRICT,
  locality_id    UUID NULL REFERENCES identity.localities (id) ON DELETE RESTRICT,
  is_active      BOOLEAN NOT NULL DEFAULT TRUE,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT ck_users_scope CHECK (
    (role = 'asc' AND district_id IS NOT NULL AND locality_id IS NOT NULL)
    OR (role = 'supervisor' AND district_id IS NOT NULL AND locality_id IS NULL)
    OR (role = 'admin' AND district_id IS NULL AND locality_id IS NULL)
  )
);

CREATE INDEX ix_localities_district_id ON identity.localities (district_id);
CREATE INDEX ix_users_district_id ON identity.users (district_id);

-- Vue lue par le service Surveillance : jamais le hash du mot de passe.
CREATE VIEW identity.user_access AS
  SELECT id, role, district_id, locality_id, is_active FROM identity.users;
