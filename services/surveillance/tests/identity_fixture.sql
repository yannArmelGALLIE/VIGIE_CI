-- TESTS UNIQUEMENT : ce fichier n'est jamais chargÃ© par Alembic.
CREATE SCHEMA identity;
CREATE TABLE identity.districts (
 id UUID PRIMARY KEY, name VARCHAR(150) NOT NULL UNIQUE,
 is_active BOOLEAN NOT NULL DEFAULT TRUE
);
CREATE TABLE identity.localities (
 id UUID PRIMARY KEY, district_id UUID NOT NULL REFERENCES identity.districts(id) ON DELETE RESTRICT,
 name VARCHAR(150) NOT NULL, latitude DOUBLE PRECISION, longitude DOUBLE PRECISION,
 is_active BOOLEAN NOT NULL DEFAULT TRUE, UNIQUE(district_id,name)
);
CREATE TABLE identity.syndromes (
 id UUID PRIMARY KEY, code VARCHAR(50) NOT NULL UNIQUE, name VARCHAR(150) NOT NULL,
 description TEXT, is_active BOOLEAN NOT NULL DEFAULT TRUE
);
CREATE TABLE identity.users (
 id UUID PRIMARY KEY, username VARCHAR(100) NOT NULL UNIQUE, full_name VARCHAR(150) NOT NULL,
 password_hash TEXT NOT NULL, role VARCHAR(20) NOT NULL CHECK(role IN ('asc','supervisor','admin')),
 district_id UUID REFERENCES identity.districts(id) ON DELETE RESTRICT,
 locality_id UUID REFERENCES identity.localities(id) ON DELETE RESTRICT,
 is_active BOOLEAN NOT NULL DEFAULT TRUE,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(), updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
 CHECK ((role='asc' AND district_id IS NOT NULL AND locality_id IS NOT NULL)
 OR (role='supervisor' AND district_id IS NOT NULL AND locality_id IS NULL)
 OR (role='admin' AND district_id IS NULL AND locality_id IS NULL))
);
CREATE FUNCTION identity.check_user_locality() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF NEW.locality_id IS NOT NULL AND NOT EXISTS (
 SELECT 1 FROM identity.localities WHERE id=NEW.locality_id AND district_id=NEW.district_id
 ) THEN RAISE EXCEPTION 'Inconsistent test user locality' USING ERRCODE='23514'; END IF;
 RETURN NEW;
END; $$;
CREATE TRIGGER check_user_locality BEFORE INSERT OR UPDATE ON identity.users
FOR EACH ROW EXECUTE FUNCTION identity.check_user_locality();
CREATE VIEW identity.user_access AS SELECT id,role,district_id,locality_id,is_active FROM identity.users;
INSERT INTO identity.districts(id,name) VALUES ('55555555-5555-4555-8555-555555555555','Autre district fictif');
INSERT INTO identity.localities(id,district_id,name) VALUES ('66666666-6666-4666-8666-666666666666','55555555-5555-4555-8555-555555555555','Autre localitÃ© fictive');
INSERT INTO identity.districts(id,name) VALUES ('11111111-1111-4111-8111-111111111111','District fictif');
INSERT INTO identity.localities(id,district_id,name) VALUES ('22222222-2222-4222-8222-222222222222','11111111-1111-4111-8111-111111111111','LocalitÃ© fictive');
INSERT INTO identity.syndromes(id,code,name) VALUES ('33333333-3333-4333-8333-333333333333','fever_only','Syndrome fictif');
INSERT INTO identity.users(id,username,full_name,password_hash,role,district_id) VALUES
 ('44444444-4444-4444-8444-444444444444','test_supervisor','Compte fictif','not-a-login-hash','supervisor','11111111-1111-4111-8111-111111111111');

INSERT INTO identity.localities(id,district_id,name) VALUES ('00000000-0000-0000-0000-000000000064','11111111-1111-4111-8111-111111111111','Bouaké');
INSERT INTO identity.localities(id,district_id,name) VALUES ('00000000-0000-0000-0000-000000000065','11111111-1111-4111-8111-111111111111','Demo 1');
INSERT INTO identity.localities(id,district_id,name) VALUES ('00000000-0000-0000-0000-000000000066','11111111-1111-4111-8111-111111111111','Demo 2');
INSERT INTO identity.localities(id,district_id,name) VALUES ('00000000-0000-0000-0000-000000000067','11111111-1111-4111-8111-111111111111','Demo 3');
INSERT INTO identity.localities(id,district_id,name) VALUES ('00000000-0000-0000-0000-000000000068','11111111-1111-4111-8111-111111111111','Demo 4');
INSERT INTO identity.localities(id,district_id,name) VALUES ('00000000-0000-0000-0000-000000000069','11111111-1111-4111-8111-111111111111','Demo 5');
INSERT INTO identity.localities(id,district_id,name,is_active) VALUES ('00000000-0000-0000-0000-000000000099','11111111-1111-4111-8111-111111111111','Inactive',false);
INSERT INTO identity.syndromes(id,code,name) VALUES ('00000000-0000-0000-0000-0000000000c8','acute_diarrhea','Fictif acute_diarrhea');
INSERT INTO identity.syndromes(id,code,name) VALUES ('00000000-0000-0000-0000-0000000000c9','fever_cough','Fictif fever_cough');
INSERT INTO identity.syndromes(id,code,name) VALUES ('00000000-0000-0000-0000-0000000000ca','fever_rash','Fictif fever_rash');
INSERT INTO identity.syndromes(id,code,name,is_active) VALUES ('00000000-0000-0000-0000-000000000199','inactive','Inactive',false);
INSERT INTO identity.users(id,username,full_name,password_hash,role,district_id,locality_id) VALUES ('00000000-0000-0000-0000-000000000301','test_asc','ASC fictif','not-a-login-hash','asc','11111111-1111-4111-8111-111111111111','22222222-2222-4222-8222-222222222222');
INSERT INTO identity.users(id,username,full_name,password_hash,role) VALUES ('00000000-0000-0000-0000-000000000302','test_admin','Admin fictif','not-a-login-hash','admin');
