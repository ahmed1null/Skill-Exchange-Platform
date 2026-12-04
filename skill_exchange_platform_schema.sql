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
    transaction_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    account_id BIGINT NOT NULL,
    request_id BIGINT,
    transaction_type VARCHAR(10) NOT NULL,
    amount NUMERIC(10,2) NOT NULL,
    transaction_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    description TEXT,
    CONSTRAINT fk_credit_transaction_account
        FOREIGN KEY (account_id) REFERENCES credit_accounts(account_id) ON DELETE RESTRICT,
    CONSTRAINT fk_credit_transaction_request
        FOREIGN KEY (request_id) REFERENCES exchange_requests(request_id) ON DELETE SET NULL,
    CONSTRAINT chk_credit_transaction_type
        CHECK (transaction_type IN ('EARN', 'SPEND')),
    CONSTRAINT chk_credit_transaction_amount
        CHECK (amount > 0)
);

CREATE TABLE sessions (
    session_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id BIGINT NOT NULL,
    teacher_id BIGINT NOT NULL,
    learner_id BIGINT NOT NULL,
    start_time TIMESTAMP NOT NULL,
    end_time TIMESTAMP NOT NULL,
    session_status VARCHAR(20) NOT NULL DEFAULT 'scheduled',
    meeting_details TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_session_request
        FOREIGN KEY (request_id) REFERENCES exchange_requests(request_id) ON DELETE CASCADE,
    CONSTRAINT fk_session_teacher
        FOREIGN KEY (teacher_id) REFERENCES users(user_id) ON DELETE RESTRICT,
    CONSTRAINT fk_session_learner
        FOREIGN KEY (learner_id) REFERENCES users(user_id) ON DELETE RESTRICT,
    CONSTRAINT chk_session_different_users CHECK (teacher_id <> learner_id),
    CONSTRAINT chk_session_time CHECK (end_time > start_time),
    CONSTRAINT chk_session_status
        CHECK (session_status IN ('scheduled', 'completed', 'cancelled', 'rescheduled'))
);

CREATE TABLE conversations (
    conversation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id BIGINT NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_conversation_request
        FOREIGN KEY (request_id) REFERENCES exchange_requests(request_id) ON DELETE CASCADE
);

CREATE TABLE messages (
    message_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    conversation_id BIGINT NOT NULL,
    sender_id BIGINT NOT NULL,
    message_text TEXT NOT NULL,
    sent_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    read_at TIMESTAMP,
    CONSTRAINT fk_message_conversation
        FOREIGN KEY (conversation_id) REFERENCES conversations(conversation_id) ON DELETE CASCADE,
    CONSTRAINT fk_message_sender
        FOREIGN KEY (sender_id) REFERENCES users(user_id) ON DELETE RESTRICT,
    CONSTRAINT chk_message_text CHECK (length(trim(message_text)) > 0),
    CONSTRAINT chk_message_read_time CHECK (read_at IS NULL OR read_at >= sent_at)
);

CREATE TABLE reviews (
    review_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id BIGINT NOT NULL,
    reviewer_id BIGINT NOT NULL,
    reviewed_user_id BIGINT NOT NULL,
    rating SMALLINT NOT NULL,
    comment TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_review_request
        FOREIGN KEY (request_id) REFERENCES exchange_requests(request_id) ON DELETE CASCADE,
    CONSTRAINT fk_review_reviewer
        FOREIGN KEY (reviewer_id) REFERENCES users(user_id) ON DELETE RESTRICT,
    CONSTRAINT fk_review_reviewed_user
        FOREIGN KEY (reviewed_user_id) REFERENCES users(user_id) ON DELETE RESTRICT,
    CONSTRAINT uq_review_per_user_per_request UNIQUE (request_id, reviewer_id),
    CONSTRAINT chk_review_rating CHECK (rating BETWEEN 1 AND 5),
    CONSTRAINT chk_review_different_users CHECK (reviewer_id <> reviewed_user_id)
);

CREATE FUNCTION validate_exchange_request()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM user_skills
        WHERE user_id = NEW.recipient_id
          AND skill_id = NEW.requested_skill_id
    ) THEN
        RAISE EXCEPTION 'Recipient does not offer the requested skill.';
    END IF;

    IF NEW.exchange_type = 'DIRECT' AND NOT EXISTS (
        SELECT 1
        FROM user_skills
        WHERE user_id = NEW.requester_id
          AND skill_id = NEW.offered_skill_id
    ) THEN
        RAISE EXCEPTION 'Requester does not offer the skill proposed in return.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_exchange_request
BEFORE INSERT OR UPDATE ON exchange_requests
FOR EACH ROW EXECUTE FUNCTION validate_exchange_request();

CREATE FUNCTION validate_session()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    req exchange_requests%ROWTYPE;
BEGIN
    SELECT * INTO req
    FROM exchange_requests
    WHERE request_id = NEW.request_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Exchange request does not exist.';
    END IF;

    IF req.request_status <> 'accepted' THEN
        RAISE EXCEPTION 'A session can only be created for an accepted exchange request.';
    END IF;

    IF NOT (
        (NEW.teacher_id = req.requester_id AND NEW.learner_id = req.recipient_id)
        OR
        (NEW.teacher_id = req.recipient_id AND NEW.learner_id = req.requester_id)
    ) THEN
        RAISE EXCEPTION 'Session teacher and learner must be the exchange participants.';
    END IF;

    IF req.exchange_type = 'CREDIT'
       AND NOT (NEW.teacher_id = req.recipient_id AND NEW.learner_id = req.requester_id) THEN
        RAISE EXCEPTION 'For a credit exchange, the recipient teaches the requester.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_session
BEFORE INSERT OR UPDATE ON sessions
FOR EACH ROW EXECUTE FUNCTION validate_session();

CREATE FUNCTION validate_message_sender()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    req exchange_requests%ROWTYPE;
BEGIN
    SELECT er.* INTO req
    FROM conversations c
    JOIN exchange_requests er ON er.request_id = c.request_id
    WHERE c.conversation_id = NEW.conversation_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Conversation or related request does not exist.';
    END IF;

    IF NEW.sender_id NOT IN (req.requester_id, req.recipient_id) THEN
        RAISE EXCEPTION 'Only participants in this exchange request can send messages.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_message_sender
BEFORE INSERT OR UPDATE ON messages
FOR EACH ROW EXECUTE FUNCTION validate_message_sender();

CREATE FUNCTION validate_review()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    req exchange_requests%ROWTYPE;
BEGIN
    SELECT * INTO req
    FROM exchange_requests
    WHERE request_id = NEW.request_id;

    IF NOT FOUND OR req.request_status <> 'completed' THEN
        RAISE EXCEPTION 'A review can only be submitted after the exchange is completed.';
    END IF;

    IF NOT (
        (NEW.reviewer_id = req.requester_id AND NEW.reviewed_user_id = req.recipient_id)
        OR
        (NEW.reviewer_id = req.recipient_id AND NEW.reviewed_user_id = req.requester_id)
    ) THEN
        RAISE EXCEPTION 'Reviews must be between the two exchange participants.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_review
BEFORE INSERT OR UPDATE ON reviews
FOR EACH ROW EXECUTE FUNCTION validate_review();

CREATE FUNCTION apply_credit_transaction()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.transaction_type = 'EARN' THEN
        UPDATE credit_accounts
        SET balance = balance + NEW.amount,
            updated_at = CURRENT_TIMESTAMP
        WHERE account_id = NEW.account_id;
    ELSE
        UPDATE credit_accounts
        SET balance = balance - NEW.amount,
            updated_at = CURRENT_TIMESTAMP
        WHERE account_id = NEW.account_id
          AND balance >= NEW.amount;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Insufficient credit balance.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_apply_credit_transaction
AFTER INSERT ON credit_transactions
FOR EACH ROW EXECUTE FUNCTION apply_credit_transaction();

CREATE INDEX idx_user_skills_skill_id ON user_skills(skill_id);
CREATE INDEX idx_wanted_skills_skill_id ON wanted_skills(skill_id);
CREATE INDEX idx_exchange_requester ON exchange_requests(requester_id);
CREATE INDEX idx_exchange_recipient ON exchange_requests(recipient_id);
CREATE INDEX idx_exchange_status ON exchange_requests(request_status);
CREATE INDEX idx_sessions_request_id ON sessions(request_id);
CREATE INDEX idx_messages_conversation_id ON messages(conversation_id);
CREATE INDEX idx_reviews_reviewed_user_id ON reviews(reviewed_user_id);

CREATE VIEW vw_user_credit_balances AS
SELECT
    u.user_id,
    u.full_name,
    u.email,
    ca.account_id,
    ca.balance
FROM users u
JOIN credit_accounts ca ON ca.user_id = u.user_id;

CREATE VIEW vw_exchange_details AS
SELECT
    er.request_id,
    er.exchange_type,
    er.request_status,
    requester.full_name AS requester_name,
    recipient.full_name AS recipient_name,
    requested.skill_name AS requested_skill,
    offered.skill_name AS offered_skill,
    er.credit_amount,
    er.created_at
FROM exchange_requests er
JOIN users requester ON requester.user_id = er.requester_id
JOIN users recipient ON recipient.user_id = er.recipient_id
JOIN skills requested ON requested.skill_id = er.requested_skill_id
LEFT JOIN skills offered ON offered.skill_id = er.offered_skill_id;

CREATE VIEW vw_user_skill_matches AS
SELECT
    ws.user_id AS learner_id,
    learner.full_name AS learner_name,
    ws.skill_id,
    s.skill_name,
    us.user_id AS teacher_id,
    teacher.full_name AS teacher_name,
    us.proficiency_level
FROM wanted_skills ws
JOIN skills s ON s.skill_id = ws.skill_id
JOIN user_skills us ON us.skill_id = ws.skill_id
JOIN users learner ON learner.user_id = ws.user_id
JOIN users teacher ON teacher.user_id = us.user_id
WHERE ws.user_id <> us.user_id
  AND teacher.account_status = 'active'
  AND learner.account_status = 'active';

COMMIT;


