-- VIGIE CI — création de la base, des rôles et des schémas (DATABASE_SCHEMA.md §5).
-- À exécuter une fois avec un superutilisateur PostgreSQL :
--   psql -U postgres -f scripts/init_db.sql
-- Remplacer les mots de passe <...> avant exécution. Ne pas commiter de vrais mots de passe.

CREATE ROLE vigie_auth LOGIN PASSWORD '<mot-de-passe-auth>';
CREATE ROLE vigie_surveillance LOGIN PASSWORD '<mot-de-passe-surveillance>';

CREATE DATABASE vigie_ci OWNER postgres ENCODING 'UTF8';
\connect vigie_ci

REVOKE CREATE ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON DATABASE vigie_ci FROM PUBLIC;
GRANT CONNECT ON DATABASE vigie_ci TO vigie_auth, vigie_surveillance;

-- Schéma identity : propriété du service Auth (migrations + écriture).
CREATE SCHEMA identity AUTHORIZATION vigie_auth;
-- Schéma surveillance : propriété du service Surveillance.
CREATE SCHEMA surveillance AUTHORIZATION vigie_surveillance;

-- gen_random_uuid() est natif depuis PostgreSQL 13.

-- ---------------------------------------------------------------------------
-- À exécuter APRÈS `npm run migrate` du service Auth (connecté en vigie_auth) :
--
--   GRANT USAGE ON SCHEMA identity TO vigie_surveillance;
--   GRANT SELECT ON identity.districts, identity.localities, identity.syndromes,
--                   identity.user_access TO vigie_surveillance;
--   GRANT REFERENCES ON identity.districts, identity.localities, identity.syndromes,
--                       identity.users TO vigie_surveillance;
--
-- Surveillance n'obtient jamais SELECT sur identity.users (hash des mots de passe).
-- ---------------------------------------------------------------------------
