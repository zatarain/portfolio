\set ON_ERROR_STOP on
\getenv app_role POSTGRES_USERNAME
\getenv app_password POSTGRES_PASSWORD
\getenv app_database POSTGRES_DB

SELECT format(
  'CREATE ROLE %I LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION',
  :'app_role'
)
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'app_role');
\gexec

SELECT format(
  'ALTER ROLE %I WITH LOGIN PASSWORD %L NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION',
  :'app_role',
  :'app_password'
);
\gexec

SELECT format('CREATE DATABASE %I OWNER %I', :'app_database', :'app_role')
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = :'app_database');
\gexec

SELECT format('ALTER DATABASE %I OWNER TO %I', :'app_database', :'app_role');
\gexec

\connect :"app_database"
CREATE EXTENSION IF NOT EXISTS fuzzystrmatch;
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS postgis_topology;
CREATE EXTENSION IF NOT EXISTS postgis_raster;
CREATE EXTENSION IF NOT EXISTS address_standardizer;
CREATE EXTENSION IF NOT EXISTS address_standardizer_data_us;
CREATE SCHEMA IF NOT EXISTS tiger;
CREATE EXTENSION IF NOT EXISTS postgis_tiger_geocoder;
