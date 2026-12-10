BEGIN;

CREATE TABLE users (
    user_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    bio TEXT,
    location VARCHAR(150),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    account_status VARCHAR(20) NOT NULL DEFAULT 'active',
    CONSTRAINT chk_users_account_status
        CHECK (account_status IN ('active', 'inactive', 'suspended'))
);

CREATE TABLE skills (
    skill_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    skill_name VARCHAR(100) NOT NULL UNIQUE,
    category VARCHAR(100) NOT NULL,
    description TEXT
);

CREATE TABLE user_skills (
    user_id BIGINT NOT NULL,
    skill_id BIGINT NOT NULL,
    proficiency_level VARCHAR(30) NOT NULL,
    description TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, skill_id),
    CONSTRAINT fk_user_skills_user
        FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_user_skills_skill
        FOREIGN KEY (skill_id) REFERENCES skills(skill_id) ON DELETE RESTRICT,
    CONSTRAINT chk_user_skills_level
        CHECK (proficiency_level IN ('beginner', 'intermediate', 'advanced', 'expert'))
);

CREATE TABLE wanted_skills (
    user_id BIGINT NOT NULL,
    skill_id BIGINT NOT NULL,
    desired_level VARCHAR(30) NOT NULL DEFAULT 'beginner',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, skill_id),
    CONSTRAINT fk_wanted_skills_user
        FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_wanted_skills_skill
        FOREIGN KEY (skill_id) REFERENCES skills(skill_id) ON DELETE RESTRICT,
    CONSTRAINT chk_wanted_skills_level
        CHECK (desired_level IN ('beginner', 'intermediate', 'advanced'))
);

CREATE TABLE exchange_requests (
    request_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    requester_id BIGINT NOT NULL,
    recipient_id BIGINT NOT NULL,
    exchange_type VARCHAR(10) NOT NULL,
    requested_skill_id BIGINT NOT NULL,
    offered_skill_id BIGINT,
    credit_amount NUMERIC(10,2),
    request_status VARCHAR(20) NOT NULL DEFAULT 'pending',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_exchange_requester
        FOREIGN KEY (requester_id) REFERENCES users(user_id) ON DELETE RESTRICT,
    CONSTRAINT fk_exchange_recipient
        FOREIGN KEY (recipient_id) REFERENCES users(user_id) ON DELETE RESTRICT,
    CONSTRAINT fk_exchange_requested_skill
        FOREIGN KEY (requested_skill_id) REFERENCES skills(skill_id) ON DELETE RESTRICT,
    CONSTRAINT fk_exchange_offered_skill
        FOREIGN KEY (offered_skill_id) REFERENCES skills(skill_id) ON DELETE RESTRICT,
    CONSTRAINT chk_exchange_different_users
        CHECK (requester_id <> recipient_id),
    CONSTRAINT chk_exchange_type
        CHECK (exchange_type IN ('DIRECT', 'CREDIT')),
    CONSTRAINT chk_exchange_status
        CHECK (request_status IN ('pending', 'accepted', 'rejected', 'cancelled', 'completed')),
    CONSTRAINT chk_exchange_model_fields
        CHECK (
            (exchange_type = 'DIRECT' AND offered_skill_id IS NOT NULL AND credit_amount IS NULL)
            OR
            (exchange_type = 'CREDIT' AND offered_skill_id IS NULL AND credit_amount IS NOT NULL AND credit_amount > 0)
        )
);

CREATE TABLE credit_accounts (
    account_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id BIGINT NOT NULL UNIQUE,
    balance NUMERIC(10,2) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_credit_account_user
        FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT chk_credit_balance CHECK (balance >= 0)
);

CREATE TABLE credit_transactions (
