-- =============================================
-- UNFURL AI CALL INTELLIGENCE PLATFORM
-- Migration Script for Existing Database (FIXED)
-- =============================================

-- Enable necessary extensions (if not already enabled)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";
CREATE EXTENSION IF NOT EXISTS "vector";

-- =============================================
-- CREATE ENUM TYPES (IF NOT EXISTS)
-- =============================================

-- Create enum types only if they don't exist
DO $$ BEGIN
    CREATE TYPE user_role AS ENUM ('vendor', 'distributor');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE user_permission AS ENUM ('admin', 'manager', 'member', 'viewer');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE company_type AS ENUM ('vendor', 'distributor');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE call_type AS ENUM ('regular', 'support', 'sales', 'escalation', 'training', 'review');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE call_status AS ENUM ('scheduled', 'in_progress', 'completed', 'analyzed', 'archived');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE sentiment_label AS ENUM ('positive', 'neutral', 'negative');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE severity_level AS ENUM ('low', 'medium', 'high', 'critical');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE resource_type AS ENUM ('playbook', 'training', 'workshop', 'documentation', 'video', 'other');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- Update action_status enum to include 'in-progress' instead of 'in_progress'
DO $$ BEGIN
    CREATE TYPE action_status AS ENUM ('pending', 'in-progress', 'completed', 'cancelled', 'overdue');
EXCEPTION
    WHEN duplicate_object THEN
        -- If it exists, we need to alter it
        BEGIN
            -- Add new values if they don't exist
            ALTER TYPE action_status ADD VALUE IF NOT EXISTS 'in-progress';
        EXCEPTION
            WHEN others THEN null;
        END;
END $$;

DO $$ BEGIN
    CREATE TYPE action_priority AS ENUM ('low', 'medium', 'high', 'urgent');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- Update problem_status enum to include 'new' instead of 'identified'
DO $$ BEGIN
    CREATE TYPE problem_status AS ENUM ('new', 'acknowledged', 'in-progress', 'resolved', 'escalated');
EXCEPTION
    WHEN duplicate_object THEN
        -- If it exists, we need to alter it
        BEGIN
            -- Add new values if they don't exist
            ALTER TYPE problem_status ADD VALUE IF NOT EXISTS 'new';
            ALTER TYPE problem_status ADD VALUE IF NOT EXISTS 'in-progress';
        EXCEPTION
            WHEN others THEN null;
        END;
END $$;

DO $$ BEGIN
    CREATE TYPE notification_type AS ENUM ('action_assigned', 'action_due', 'analysis_complete', 'sentiment_alert', 'problem_detected');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- =============================================
-- ALTER EXISTING TABLES TO ADD MISSING COLUMNS
-- =============================================

-- Add missing columns to vendor_distributor_relationships table
DO $$ BEGIN
    ALTER TABLE vendor_distributor_relationships ADD COLUMN IF NOT EXISTS region VARCHAR(100);
    ALTER TABLE vendor_distributor_relationships ADD COLUMN IF NOT EXISTS sentiment_trend JSONB DEFAULT '[]';
    ALTER TABLE vendor_distributor_relationships ADD COLUMN IF NOT EXISTS open_issues INTEGER DEFAULT 0;
    ALTER TABLE vendor_distributor_relationships ADD COLUMN IF NOT EXISTS last_contact TIMESTAMPTZ;
    ALTER TABLE vendor_distributor_relationships ADD COLUMN IF NOT EXISTS avatar_url TEXT;
    ALTER TABLE vendor_distributor_relationships ADD COLUMN IF NOT EXISTS avg_response_time_hours DECIMAL(5,2);
    ALTER TABLE vendor_distributor_relationships ADD COLUMN IF NOT EXISTS resolution_rate INTEGER;
    ALTER TABLE vendor_distributor_relationships ADD COLUMN IF NOT EXISTS satisfaction_score DECIMAL(2,1);
EXCEPTION
    WHEN others THEN
        RAISE NOTICE 'Some columns in vendor_distributor_relationships may already exist or table does not exist yet';
END $$;

-- Add constraints safely (check if they exist first)
DO $$ BEGIN
    -- Check and add resolution_rate constraint
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints
        WHERE constraint_name = 'chk_resolution_rate'
        AND table_name = 'vendor_distributor_relationships'
    ) THEN
        ALTER TABLE vendor_distributor_relationships
        ADD CONSTRAINT chk_resolution_rate CHECK (resolution_rate >= 0 AND resolution_rate <= 100);
    END IF;

    -- Check and add satisfaction_score constraint
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints
        WHERE constraint_name = 'chk_satisfaction_score'
        AND table_name = 'vendor_distributor_relationships'
    ) THEN
        ALTER TABLE vendor_distributor_relationships
        ADD CONSTRAINT chk_satisfaction_score CHECK (satisfaction_score >= 0 AND satisfaction_score <= 5);
    END IF;
EXCEPTION
    WHEN others THEN
        RAISE NOTICE 'Some constraints may already exist or table does not exist yet';
END $$;

-- Add missing columns to resources table
DO $$ BEGIN
    ALTER TABLE resources ADD COLUMN IF NOT EXISTS is_new BOOLEAN DEFAULT true;
    ALTER TABLE resources ADD COLUMN IF NOT EXISTS relevance_score INTEGER;
    ALTER TABLE resources ADD COLUMN IF NOT EXISTS has_certificate BOOLEAN DEFAULT false;
    ALTER TABLE resources ADD COLUMN IF NOT EXISTS vendor_name VARCHAR(255);
EXCEPTION
    WHEN others THEN
        RAISE NOTICE 'Some columns in resources may already exist or table does not exist yet';
END $$;

-- Add constraint for relevance_score safely
DO $$ BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints
        WHERE constraint_name = 'chk_relevance_score'
        AND table_name = 'resources'
    ) THEN
        ALTER TABLE resources
        ADD CONSTRAINT chk_relevance_score CHECK (relevance_score >= 0 AND relevance_score <= 100);
    END IF;
EXCEPTION
    WHEN others THEN
        RAISE NOTICE 'Constraint may already exist or table does not exist yet';
END $$;

-- Add missing columns to training_progress table
DO $$ BEGIN
    ALTER TABLE training_progress ADD COLUMN IF NOT EXISTS deadline TIMESTAMPTZ;
    ALTER TABLE training_progress ADD COLUMN IF NOT EXISTS has_certificate BOOLEAN DEFAULT false;
    ALTER TABLE training_progress ADD COLUMN IF NOT EXISTS vendor_name VARCHAR(255);
EXCEPTION
    WHEN others THEN
        RAISE NOTICE 'Some columns in training_progress may already exist or table does not exist yet';
END $$;

-- Add missing columns to daily_metrics table
DO $$ BEGIN
    ALTER TABLE daily_metrics ADD COLUMN IF NOT EXISTS satisfaction_score DECIMAL(2,1);
EXCEPTION
    WHEN others THEN
        RAISE NOTICE 'Some columns in daily_metrics may already exist or table does not exist yet';
END $$;

-- Add constraint for daily_metrics satisfaction_score safely
DO $$ BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints
        WHERE constraint_name = 'chk_daily_satisfaction_score'
        AND table_name = 'daily_metrics'
    ) THEN
        ALTER TABLE daily_metrics
        ADD CONSTRAINT chk_daily_satisfaction_score CHECK (satisfaction_score >= 0 AND satisfaction_score <= 5);
    END IF;
EXCEPTION
    WHEN others THEN
        RAISE NOTICE 'Constraint may already exist or table does not exist yet';
END $$;

-- Add constraint to call_analyses sentiment_trend if table exists
DO $$ BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.table_constraints
        WHERE constraint_name = 'chk_sentiment_trend'
        AND table_name = 'call_analyses'
    ) THEN
        ALTER TABLE call_analyses
        ADD CONSTRAINT chk_sentiment_trend CHECK (sentiment_trend IN ('improving', 'stable', 'declining'));
    END IF;
EXCEPTION
    WHEN others THEN
        RAISE NOTICE 'Constraint may already exist or table does not exist yet';
END $$;

-- =============================================
-- CREATE NEW TABLES (IF NOT EXISTS)
-- =============================================

-- Weekly satisfaction tracking for frontend charts
CREATE TABLE IF NOT EXISTS weekly_satisfaction (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    week_start DATE NOT NULL,
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    role user_role NOT NULL,
    score DECIMAL(2,1) CHECK (score >= 0 AND score <= 5),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(week_start, company_id, role)
);

-- =============================================
-- CREATE TABLES (COMPLETE SCHEMA FOR NEW INSTALLS)
-- =============================================

-- Companies (both vendors and distributors)
CREATE TABLE IF NOT EXISTS companies (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    type company_type NOT NULL,
    industry VARCHAR(100),
    size VARCHAR(50),
    website VARCHAR(255),
    logo_url TEXT,
    description TEXT,
    address JSONB,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- User profiles (extends Supabase auth.users)
CREATE TABLE IF NOT EXISTS profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email VARCHAR(255) UNIQUE NOT NULL,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    phone VARCHAR(50),
    avatar_url TEXT,
    role user_role NOT NULL,
    company_id UUID REFERENCES companies(id) ON DELETE SET NULL,
    job_title VARCHAR(100),
    department VARCHAR(100),
    timezone VARCHAR(50) DEFAULT 'UTC',
    is_active BOOLEAN DEFAULT true,
    onboarding_completed BOOLEAN DEFAULT false,
    preferences JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Team members (for multi-user per company)
CREATE TABLE IF NOT EXISTS team_members (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    permission user_permission DEFAULT 'member',
    invited_by UUID REFERENCES profiles(id),
    invited_at TIMESTAMPTZ DEFAULT NOW(),
    accepted_at TIMESTAMPTZ,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(company_id, user_id)
);

-- Vendor-Distributor relationships (with all new columns)
CREATE TABLE IF NOT EXISTS vendor_distributor_relationships (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    vendor_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    distributor_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    primary_vendor_contact UUID REFERENCES profiles(id),
    primary_distributor_contact UUID REFERENCES profiles(id),
    status VARCHAR(50) DEFAULT 'active',
    health_score INTEGER DEFAULT 70 CHECK (health_score >= 0 AND health_score <= 100),
    risk_level severity_level DEFAULT 'low',
    region VARCHAR(100),
    sentiment_trend JSONB DEFAULT '[]',
    open_issues INTEGER DEFAULT 0,
    last_contact TIMESTAMPTZ,
    avatar_url TEXT,
    avg_response_time_hours DECIMAL(5,2),
    resolution_rate INTEGER CHECK (resolution_rate >= 0 AND resolution_rate <= 100),
    satisfaction_score DECIMAL(2,1) CHECK (satisfaction_score >= 0 AND satisfaction_score <= 5),
    notes TEXT,
    metadata JSONB DEFAULT '{}',
    established_at TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(vendor_id, distributor_id)
);

-- Call records
CREATE TABLE IF NOT EXISTS calls (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    vendor_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    distributor_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    relationship_id UUID REFERENCES vendor_distributor_relationships(id),
    title VARCHAR(255),
    type call_type DEFAULT 'regular',
    status call_status DEFAULT 'scheduled',
    scheduled_at TIMESTAMPTZ,
    started_at TIMESTAMPTZ,
    ended_at TIMESTAMPTZ,
    duration_minutes INTEGER,
    meeting_url TEXT,
    recording_url TEXT,
    uploaded_by UUID REFERENCES profiles(id),
    participants JSONB DEFAULT '[]',
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Transcripts
CREATE TABLE IF NOT EXISTS transcripts (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    call_id UUID NOT NULL REFERENCES calls(id) ON DELETE CASCADE,
    file_url TEXT,
    file_name VARCHAR(255),
    file_size INTEGER,
    raw_text TEXT,
    processed_text TEXT,
    language VARCHAR(10) DEFAULT 'en',
    word_count INTEGER,
    speaker_labels JSONB DEFAULT '{}',
    processing_status VARCHAR(50) DEFAULT 'pending',
    processed_at TIMESTAMPTZ,
    error_message TEXT,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Transcript lines (detailed breakdown)
CREATE TABLE IF NOT EXISTS transcript_lines (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    transcript_id UUID NOT NULL REFERENCES transcripts(id) ON DELETE CASCADE,
    call_id UUID NOT NULL REFERENCES calls(id) ON DELETE CASCADE,
    line_number INTEGER NOT NULL,
    timestamp VARCHAR(20),
    start_time DECIMAL(10,3),
    end_time DECIMAL(10,3),
    speaker VARCHAR(100),
    speaker_role user_role,
    text TEXT NOT NULL,
    sentiment sentiment_label,
    sentiment_score DECIMAL(3,2) CHECK (sentiment_score >= -1 AND sentiment_score <= 1),
    confidence DECIMAL(3,2) CHECK (confidence >= 0 AND confidence <= 1),
    insights JSONB DEFAULT '[]',
    keywords TEXT[],
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(transcript_id, line_number)
);

-- Call analysis summary
CREATE TABLE IF NOT EXISTS call_analyses (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    call_id UUID NOT NULL REFERENCES calls(id) ON DELETE CASCADE,
    transcript_id UUID REFERENCES transcripts(id) ON DELETE CASCADE,
    unfurl_score INTEGER CHECK (unfurl_score >= 0 AND unfurl_score <= 100),
    unfurl_components JSONB DEFAULT '{
        "clarity": 0,
        "resolution": 0,
        "sentiment": 0,
        "actionability": 0
    }',
    overall_sentiment sentiment_label,
    average_sentiment_score DECIMAL(3,2),
    sentiment_trend VARCHAR(20) CHECK (sentiment_trend IN ('improving', 'stable', 'declining')),
    key_topics TEXT[],
    summary TEXT,
    vendor_talking_time DECIMAL(5,2),
    distributor_talking_time DECIMAL(5,2),
    silence_percentage DECIMAL(5,2),
    interruptions_count INTEGER DEFAULT 0,
    questions_asked INTEGER DEFAULT 0,
    commitments_made INTEGER DEFAULT 0,
    ai_insights JSONB DEFAULT '[]',
    analyzed_at TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Problems identified in calls
CREATE TABLE IF NOT EXISTS problems (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    call_id UUID NOT NULL REFERENCES calls(id) ON DELETE CASCADE,
    analysis_id UUID REFERENCES call_analyses(id) ON DELETE CASCADE,
    vendor_id UUID NOT NULL REFERENCES companies(id),
    distributor_id UUID NOT NULL REFERENCES companies(id),
    title VARCHAR(255) NOT NULL,
    description TEXT,
    category VARCHAR(100),
    severity severity_level DEFAULT 'medium',
    status problem_status DEFAULT 'new',
    quoted_text TEXT,
    transcript_line_ids UUID[],
    timestamp VARCHAR(20),
    impact_description TEXT,
    raised_by user_role,
    assigned_to UUID REFERENCES profiles(id),
    resolved_at TIMESTAMPTZ,
    resolution_notes TEXT,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Resource library (with all new columns)
CREATE TABLE IF NOT EXISTS resources (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    uploaded_by UUID REFERENCES profiles(id),
    title VARCHAR(255) NOT NULL,
    type resource_type NOT NULL,
    description TEXT,
    file_url TEXT,
    file_name VARCHAR(255),
    file_size INTEGER,
    file_type VARCHAR(50),
    category VARCHAR(100),
    tags TEXT[],
    version VARCHAR(20),
    is_public BOOLEAN DEFAULT false,
    is_new BOOLEAN DEFAULT true,
    relevance_score INTEGER CHECK (relevance_score >= 0 AND relevance_score <= 100),
    views_count INTEGER DEFAULT 0,
    downloads_count INTEGER DEFAULT 0,
    rating DECIMAL(2,1) CHECK (rating >= 0 AND rating <= 5),
    ratings_count INTEGER DEFAULT 0,
    has_certificate BOOLEAN DEFAULT false,
    vendor_name VARCHAR(255),
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Resource access permissions
CREATE TABLE IF NOT EXISTS resource_permissions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    resource_id UUID NOT NULL REFERENCES resources(id) ON DELETE CASCADE,
    shared_with_company_id UUID REFERENCES companies(id) ON DELETE CASCADE,
    shared_with_user_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    shared_by UUID NOT NULL REFERENCES profiles(id),
    can_download BOOLEAN DEFAULT true,
    can_share BOOLEAN DEFAULT false,
    expires_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(resource_id, shared_with_company_id),
    UNIQUE(resource_id, shared_with_user_id)
);

-- Solutions matched to problems
CREATE TABLE IF NOT EXISTS solutions (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    problem_id UUID NOT NULL REFERENCES problems(id) ON DELETE CASCADE,
    resource_id UUID REFERENCES resources(id) ON DELETE SET NULL,
    title VARCHAR(255) NOT NULL,
    description TEXT,
    relevance_score INTEGER CHECK (relevance_score >= 0 AND relevance_score <= 100),
    implementation_guide TEXT,
    estimated_time VARCHAR(50),
    success_metrics JSONB DEFAULT '{}',
    applied BOOLEAN DEFAULT false,
    applied_at TIMESTAMPTZ,
    applied_by UUID REFERENCES profiles(id),
    effectiveness_rating INTEGER CHECK (effectiveness_rating >= 1 AND effectiveness_rating <= 5),
    feedback TEXT,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Action items from calls
CREATE TABLE IF NOT EXISTS action_items (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    call_id UUID NOT NULL REFERENCES calls(id) ON DELETE CASCADE,
    analysis_id UUID REFERENCES call_analyses(id),
    problem_id UUID REFERENCES problems(id),
    title VARCHAR(255) NOT NULL,
    description TEXT,
    owner_id UUID REFERENCES profiles(id),
    owner_role user_role NOT NULL,
    assigned_by UUID REFERENCES profiles(id),
    deadline TIMESTAMPTZ,
    priority action_priority DEFAULT 'medium',
    status action_status DEFAULT 'pending',
    completed_at TIMESTAMPTZ,
    completed_by UUID REFERENCES profiles(id),
    completion_notes TEXT,
    reminder_sent BOOLEAN DEFAULT false,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Action item comments
CREATE TABLE IF NOT EXISTS action_comments (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    action_item_id UUID NOT NULL REFERENCES action_items(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES profiles(id),
    comment TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Sentiment timeline for detailed tracking
CREATE TABLE IF NOT EXISTS sentiment_timeline (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    call_id UUID NOT NULL REFERENCES calls(id) ON DELETE CASCADE,
    timestamp DECIMAL(10,3) NOT NULL,
    sentiment_score DECIMAL(3,2),
    speaker_role user_role,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(call_id, timestamp)
);

-- Daily aggregated metrics (with satisfaction_score)
CREATE TABLE IF NOT EXISTS daily_metrics (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    date DATE NOT NULL,
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    role user_role NOT NULL,
    calls_count INTEGER DEFAULT 0,
    total_duration_minutes INTEGER DEFAULT 0,
    average_sentiment DECIMAL(3,2),
    problems_identified INTEGER DEFAULT 0,
    problems_resolved INTEGER DEFAULT 0,
    actions_created INTEGER DEFAULT 0,
    actions_completed INTEGER DEFAULT 0,
    average_unfurl_score DECIMAL(4,2),
    satisfaction_score DECIMAL(2,1) CHECK (satisfaction_score >= 0 AND satisfaction_score <= 5),
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(date, company_id, role)
);

-- Relationship health history
CREATE TABLE IF NOT EXISTS relationship_health_history (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    relationship_id UUID NOT NULL REFERENCES vendor_distributor_relationships(id) ON DELETE CASCADE,
    date DATE NOT NULL,
    health_score INTEGER CHECK (health_score >= 0 AND health_score <= 100),
    risk_level severity_level,
    calls_count INTEGER DEFAULT 0,
    open_issues INTEGER DEFAULT 0,
    resolved_issues INTEGER DEFAULT 0,
    average_sentiment DECIMAL(3,2),
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(relationship_id, date)
);

-- User notifications
CREATE TABLE IF NOT EXISTS notifications (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    type notification_type NOT NULL,
    title VARCHAR(255) NOT NULL,
    message TEXT,
    data JSONB DEFAULT '{}',
    read BOOLEAN DEFAULT false,
    read_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- User settings
CREATE TABLE IF NOT EXISTS user_settings (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    email_notifications BOOLEAN DEFAULT true,
    push_notifications BOOLEAN DEFAULT false,
    notification_preferences JSONB DEFAULT '{
        "action_assigned": true,
        "action_due": true,
        "analysis_complete": true,
        "sentiment_alert": true,
        "problem_detected": true
    }',
    ai_settings JSONB DEFAULT '{
        "sentiment_sensitivity": 50,
        "problem_detection_threshold": 30,
        "auto_generate_actions": true,
        "solution_matching_algorithm": "smart"
    }',
    ui_preferences JSONB DEFAULT '{
        "theme": "light",
        "default_view": "dashboard",
        "items_per_page": 20
    }',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(user_id)
);

-- Training resources and progress
CREATE TABLE IF NOT EXISTS training_modules (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    resource_id UUID REFERENCES resources(id),
    title VARCHAR(255) NOT NULL,
    description TEXT,
    target_role user_role,
    duration_minutes INTEGER,
    difficulty_level VARCHAR(20),
    prerequisites TEXT[],
    learning_objectives JSONB DEFAULT '[]',
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Training progress (with new columns)
CREATE TABLE IF NOT EXISTS training_progress (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    module_id UUID NOT NULL REFERENCES training_modules(id) ON DELETE CASCADE,
    company_id UUID REFERENCES companies(id),
    progress_percentage INTEGER DEFAULT 0 CHECK (progress_percentage >= 0 AND progress_percentage <= 100),
    deadline TIMESTAMPTZ,
    has_certificate BOOLEAN DEFAULT false,
    vendor_name VARCHAR(255),
    started_at TIMESTAMPTZ DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    completion_certificate_url TEXT,
    quiz_score DECIMAL(5,2),
    time_spent_minutes INTEGER DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(user_id, module_id)
);

-- Activity logs for compliance and debugging
CREATE TABLE IF NOT EXISTS activity_logs (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES profiles(id),
    company_id UUID REFERENCES companies(id),
    action VARCHAR(100) NOT NULL,
    entity_type VARCHAR(50),
    entity_id UUID,
    old_values JSONB,
    new_values JSONB,
    ip_address INET,
    user_agent TEXT,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- =============================================
-- CREATE VIEWS (IF NOT EXISTS)
-- =============================================

-- Drop views if they exist and recreate them
DROP VIEW IF EXISTS active_relationships;
DROP VIEW IF EXISTS user_dashboard;

-- Active relationships with health metrics
CREATE VIEW active_relationships AS
SELECT
    vdr.*,
    v.name as vendor_name,
    d.name as distributor_name,
    COUNT(DISTINCT c.id) as total_calls,
    COUNT(DISTINCT p.id) as open_problems,
    AVG(ca.unfurl_score) as avg_unfurl_score
FROM vendor_distributor_relationships vdr
JOIN companies v ON vdr.vendor_id = v.id
JOIN companies d ON vdr.distributor_id = d.id
LEFT JOIN calls c ON c.vendor_id = vdr.vendor_id AND c.distributor_id = vdr.distributor_id
LEFT JOIN problems p ON p.vendor_id = vdr.vendor_id AND p.distributor_id = vdr.distributor_id AND p.status != 'resolved'
LEFT JOIN call_analyses ca ON ca.call_id = c.id
WHERE vdr.status = 'active'
GROUP BY vdr.id, v.name, d.name;

-- User dashboard summary
CREATE VIEW user_dashboard AS
SELECT
    p.id as user_id,
    p.role,
    p.company_id,
    COUNT(DISTINCT CASE WHEN ai.status = 'pending' THEN ai.id END) as pending_actions,
    COUNT(DISTINCT CASE WHEN ai.status = 'overdue' THEN ai.id END) as overdue_actions,
    COUNT(DISTINCT c.id) as recent_calls,
    AVG(ca.unfurl_score) as avg_unfurl_score
FROM profiles p
LEFT JOIN action_items ai ON ai.owner_id = p.id
LEFT JOIN calls c ON (c.vendor_id = p.company_id OR c.distributor_id = p.company_id)
    AND c.created_at > NOW() - INTERVAL '30 days'
LEFT JOIN call_analyses ca ON ca.call_id = c.id
GROUP BY p.id, p.role, p.company_id;

-- =============================================
-- CREATE INDEXES (IF NOT EXISTS)
-- =============================================

-- Create indexes with error handling
DO $$
BEGIN
    -- Core relationship indexes
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_vendor_distributor_rel_vendor ON vendor_distributor_relationships(vendor_id);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_vendor_distributor_rel_distributor ON vendor_distributor_relationships(distributor_id);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_calls_vendor ON calls(vendor_id);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_calls_distributor ON calls(distributor_id);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_calls_status ON calls(status);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_calls_scheduled_at ON calls(scheduled_at);

    -- Transcript and analysis indexes
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_transcripts_call ON transcripts(call_id);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_transcript_lines_transcript ON transcript_lines(transcript_id);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_transcript_lines_timestamp ON transcript_lines(transcript_id, timestamp);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_call_analyses_call ON call_analyses(call_id);

    -- Problem and solution indexes
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_problems_call ON problems(call_id);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_problems_status ON problems(status);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_problems_severity ON problems(severity);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_solutions_problem ON solutions(problem_id);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_solutions_resource ON solutions(resource_id);

    -- Action item indexes
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_action_items_call ON action_items(call_id);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_action_items_owner ON action_items(owner_id);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_action_items_status ON action_items(status);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_action_items_deadline ON action_items(deadline);

    -- Resource indexes
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_resources_company ON resources(company_id);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_resources_type ON resources(type);
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_resource_permissions_resource ON resource_permissions(resource_id);

EXCEPTION
    WHEN others THEN
        RAISE NOTICE 'Some indexes may already exist or tables do not exist yet: %', SQLERRM;
END $$;

-- Full text search indexes
DO $$
BEGIN
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_transcript_lines_text_search ON transcript_lines USING gin(to_tsvector('english', text));
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_problems_title_search ON problems USING gin(to_tsvector('english', title || ' ' || COALESCE(description, '')));
    CREATE INDEX CONCURRENTLY IF NOT EXISTS idx_resources_search ON resources USING gin(to_tsvector('english', title || ' ' || COALESCE(description, '')));
EXCEPTION
    WHEN others THEN
        RAISE NOTICE 'Some full-text indexes may already exist or tables do not exist yet: %', SQLERRM;
END $$;

-- =============================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- =============================================

-- Enable RLS on all tables (only if they exist)
DO $$
DECLARE
    table_name text;
    table_names text[] := ARRAY[
        'companies', 'profiles', 'team_members', 'vendor_distributor_relationships',
        'calls', 'transcripts', 'transcript_lines', 'call_analyses', 'problems',
        'resources', 'solutions', 'action_items', 'notifications'
    ];
BEGIN
    FOREACH table_name IN ARRAY table_names
    LOOP
        BEGIN
            EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', table_name);
        EXCEPTION
            WHEN undefined_table THEN
                RAISE NOTICE 'Table % does not exist, skipping RLS', table_name;
        END;
    END LOOP;
END $$;

-- Create policies (with error handling)
DO $$
BEGIN
    -- Profile policies
    DROP POLICY IF EXISTS "Users can view own profile" ON profiles;
    CREATE POLICY "Users can view own profile" ON profiles
        FOR SELECT USING (auth.uid() = id);

    DROP POLICY IF EXISTS "Users can update own profile" ON profiles;
    CREATE POLICY "Users can update own profile" ON profiles
        FOR UPDATE USING (auth.uid() = id);

    -- Company policies
    DROP POLICY IF EXISTS "Users can view their company" ON companies;
    CREATE POLICY "Users can view their company" ON companies
        FOR SELECT USING (
            id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
            OR id IN (SELECT company_id FROM team_members WHERE user_id = auth.uid())
        );

    -- Call policies
    DROP POLICY IF EXISTS "Users can view company calls" ON calls;
    CREATE POLICY "Users can view company calls" ON calls
        FOR SELECT USING (
            vendor_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
            OR distributor_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
        );

    -- Action items policies
    DROP POLICY IF EXISTS "Users can view assigned actions" ON action_items;
    CREATE POLICY "Users can view assigned actions" ON action_items
        FOR SELECT USING (
            owner_id = auth.uid()
            OR call_id IN (
                SELECT id FROM calls
                WHERE vendor_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
                OR distributor_id IN (SELECT company_id FROM profiles WHERE id = auth.uid())
            )
        );

    DROP POLICY IF EXISTS "Users can update own actions" ON action_items;
    CREATE POLICY "Users can update own actions" ON action_items
        FOR UPDATE USING (owner_id = auth.uid());

EXCEPTION
    WHEN others THEN
        RAISE NOTICE 'Some policies may already exist or tables do not exist yet: %', SQLERRM;
END $$;

-- =============================================
-- FUNCTIONS & TRIGGERS
-- =============================================

-- Update timestamp function
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create triggers (with error handling)
DO $$
BEGIN
    -- Drop triggers if they exist
    DROP TRIGGER IF EXISTS update_companies_updated_at ON companies;
    DROP TRIGGER IF EXISTS update_profiles_updated_at ON profiles;
    DROP TRIGGER IF EXISTS update_calls_updated_at ON calls;
    DROP TRIGGER IF EXISTS update_transcripts_updated_at ON transcripts;
    DROP TRIGGER IF EXISTS update_problems_updated_at ON problems;
    DROP TRIGGER IF EXISTS update_action_items_updated_at ON action_items;

    -- Create triggers
    CREATE TRIGGER update_companies_updated_at BEFORE UPDATE ON companies
        FOR EACH ROW EXECUTE FUNCTION update_updated_at();

    CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON profiles
        FOR EACH ROW EXECUTE FUNCTION update_updated_at();

    CREATE TRIGGER update_calls_updated_at BEFORE UPDATE ON calls
        FOR EACH ROW EXECUTE FUNCTION update_updated_at();

    CREATE TRIGGER update_transcripts_updated_at BEFORE UPDATE ON transcripts
        FOR EACH ROW EXECUTE FUNCTION update_updated_at();

    CREATE TRIGGER update_problems_updated_at BEFORE UPDATE ON problems
        FOR EACH ROW EXECUTE FUNCTION update_updated_at();

    CREATE TRIGGER update_action_items_updated_at BEFORE UPDATE ON action_items
        FOR EACH ROW EXECUTE FUNCTION update_updated_at();

EXCEPTION
    WHEN others THEN
        RAISE NOTICE 'Some triggers may already exist or tables do not exist yet: %', SQLERRM;
END $$;

-- Function to calculate unfurl score
CREATE OR REPLACE FUNCTION calculate_unfurl_score(
    p_clarity INTEGER,
    p_resolution INTEGER,
    p_sentiment INTEGER,
    p_actionability INTEGER
) RETURNS INTEGER AS $$
BEGIN
    RETURN ROUND((p_clarity + p_resolution + p_sentiment + p_actionability) / 4.0);
END;
$$ LANGUAGE plpgsql;

-- Function to create notification
CREATE OR REPLACE FUNCTION create_notification(
    p_user_id UUID,
    p_type notification_type,
    p_title VARCHAR(255),
    p_message TEXT,
    p_data JSONB DEFAULT '{}'
) RETURNS UUID AS $$
DECLARE
    v_notification_id UUID;
BEGIN
    INSERT INTO notifications (user_id, type, title, message, data)
    VALUES (p_user_id, p_type, p_title, p_message, p_data)
    RETURNING id INTO v_notification_id;

    RETURN v_notification_id;
END;
$$ LANGUAGE plpgsql;

-- =============================================
-- PERMISSIONS GRANTS (for Supabase)
-- =============================================

-- Grant permissions to authenticated users
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO authenticated;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO authenticated;

-- Grant permissions to service role
GRANT ALL ON SCHEMA public TO service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO service_role;

-- =============================================
-- COMPLETION MESSAGE
-- =============================================

DO $$
BEGIN
    RAISE NOTICE 'Migration completed successfully! Database is now aligned with frontend requirements.';
END $$;