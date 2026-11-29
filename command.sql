
-- 1. USERS & PSEUDONYMOUS PROFILES (No rank, unit, or exact address columns)
CREATE TABLE users (
    user_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    auth_provider_hash TEXT UNIQUE NOT NULL,
    display_alias VARCHAR(50) NOT NULL,
    service_status VARCHAR(30) CHECK (service_status IN ('active_family', 'veteran_family', 'caregiver', 'provider_staff')),
    preferred_lang VARCHAR(10) DEFAULT 'en',
    postal_zone VARCHAR(10), -- Coarse prefix only (e.g., first 3 digits)
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. HOUSEHOLDS & SCOPED MEMBERSHIPS
CREATE TABLE households (
    household_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    encrypted_key_bundle BYTEA NOT NULL, -- Wrapped household DEK
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE household_members (
    household_id UUID REFERENCES households(household_id) ON DELETE CASCADE,
    user_id UUID REFERENCES users(user_id) ON DELETE CASCADE,
    role VARCHAR(25) CHECK (role IN ('family_admin', 'family_member', 'extended_caregiver')),
    access_expires_at TIMESTAMPTZ, -- Optional time-bound access for temporary caregivers
    PRIMARY KEY (household_id, user_id)
);

-- 3. AUTHORIZED WELFARE ORGANIZATIONS & VERIFIED DIRECTORY
CREATE TABLE organizations (
    org_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(150) NOT NULL,
    verification_status VARCHAR(20) CHECK (verification_status IN ('pending', 'verified', 'suspended')),
    license_tier VARCHAR(20) CHECK (license_tier IN ('provider', 'enterprise')),
    verified_at TIMESTAMPTZ
);

CREATE TABLE directory_resources (
    resource_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    org_id UUID REFERENCES organizations(org_id) ON DELETE CASCADE,
    pillar VARCHAR(30) CHECK (pillar IN ('healthcare', 'education', 'housing_finance', 'caregiver_mental_health')),
    region_code VARCHAR(20) NOT NULL,
    contact_channels JSONB NOT NULL, -- Phone, portal URL, walk-in hours
    last_verified_at TIMESTAMPTZ NOT NULL,
    audit_due_at TIMESTAMPTZ GENERATED ALWAYS AS (last_verified_at + INTERVAL '90 days') STORED,
    is_stale BOOLEAN DEFAULT FALSE
);

CREATE TABLE resource_localizations (
    resource_id UUID REFERENCES directory_resources(resource_id) ON DELETE CASCADE,
    lang_code VARCHAR(10) NOT NULL,
    title VARCHAR(200) NOT NULL,
    plain_summary TEXT NOT NULL,
    eligibility_checklist JSONB NOT NULL,
    PRIMARY KEY (resource_id, lang_code)
);

-- 4. RELOCATION & TRANSITION PLANNER
CREATE TABLE relocation_plans (
    plan_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    household_id UUID REFERENCES households(household_id) ON DELETE CASCADE,
    target_region_code VARCHAR(20) NOT NULL,
    move_window_month DATE NOT NULL, -- Stored as 1st of month only (no exact travel day)
    life_stage_tags TEXT[] DEFAULT '{}' -- e.g., {'school_age', 'pet_relocation'}
);

CREATE TABLE relocation_tasks (
    task_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    plan_id UUID REFERENCES relocation_plans(plan_id) ON DELETE CASCADE,
    timeline_bucket VARCHAR(15) CHECK (timeline_bucket IN ('T-90', 'T-60', 'T-30', 'T-7', 'T+30', 'T+60')),
    encrypted_payload BYTEA NOT NULL, -- Title, notes, checklist items (encrypted client-side)
    visibility_scope VARCHAR(20) CHECK (visibility_scope IN ('private', 'household_only', 'caregiver_shared')),
    is_completed BOOLEAN DEFAULT FALSE,
    completed_at TIMESTAMPTZ
);

-- 5. FAMILY COORDINATION CALENDAR
CREATE TABLE calendar_events (
    event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    household_id UUID REFERENCES households(household_id) ON DELETE CASCADE,
    owner_user_id UUID REFERENCES users(user_id),
    encrypted_event_blob BYTEA NOT NULL, -- Title, general category, notes
    start_time TIMESTAMPTZ NOT NULL,
    end_time TIMESTAMPTZ NOT NULL,
    visibility_scope VARCHAR(20) CHECK (visibility_scope IN ('private', 'household_only', 'caregiver_shared'))
);

-- 6. MODERATED PEER COMMUNITIES
CREATE TABLE community_channels (
    channel_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    region_code VARCHAR(20) NOT NULL,
    topic VARCHAR(50) NOT NULL -- e.g., 'new_arrivals', 'spouse_careers', 'special_needs'
);

CREATE TABLE community_posts (
    post_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    channel_id UUID REFERENCES community_channels(channel_id) ON DELETE CASCADE,
    author_id UUID REFERENCES users(user_id) ON DELETE SET NULL,
    body TEXT NOT NULL,
    opsec_scan_status VARCHAR(20) CHECK (opsec_scan_status IN ('passed', 'flagged', 'blocked')),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 7. ANONYMIZED IMPACT TELEMETRY (Zero foreign keys to users or households)
CREATE TABLE impact_metrics_daily (
    metric_date DATE NOT NULL,
    region_code VARCHAR(20) NOT NULL,
    pillar VARCHAR(30),
    metric_type VARCHAR(40) NOT NULL, -- 'resource_referral', 'task_completed', 'pulse_burden_score'
    cohort_count INT NOT NULL CHECK (cohort_count >= 25), -- Enforces k-anonymity
    aggregated_value NUMERIC NOT NULL,
    PRIMARY KEY (metric_date, region_code, pillar, metric_type)
);