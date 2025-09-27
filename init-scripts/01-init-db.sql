-- Initialize Keycloak database
-- This script runs when PostgreSQL container starts for the first time

-- Create additional databases if needed
-- CREATE DATABASE keycloak_backup;

-- Set up additional users if required
-- CREATE USER keycloak_readonly WITH PASSWORD 'readonly_password';
-- GRANT CONNECT ON DATABASE keycloak TO keycloak_readonly;
-- GRANT USAGE ON SCHEMA public TO keycloak_readonly;
-- GRANT SELECT ON ALL TABLES IN SCHEMA public TO keycloak_readonly;

-- Enable extensions that might be useful
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- Create indexes for better performance (these will be created by Keycloak, but we can add custom ones)
-- CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_user_username ON user_entity (username);
-- CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_user_email ON user_entity (email);

-- Log the initialization
DO $$
BEGIN
    RAISE NOTICE 'Keycloak database initialization completed successfully';
END $$;
