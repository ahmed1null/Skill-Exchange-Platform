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
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (skill_id) REFERENCES skills(skill_id) ON DELETE RESTRICT,
    CHECK (proficiency_level IN
        ('beginner', 'intermediate', 'advanced', 'expert'))
);

CREATE TABLE wanted_skills (
    user_id BIGINT NOT NULL,
    skill_id BIGINT NOT NULL,
    desired_level VARCHAR(30) NOT NULL DEFAULT 'beginner',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, skill_id),
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (skill_id) REFERENCES skills(skill_id) ON DELETE RESTRICT,
    CHECK (desired_level IN
        ('beginner', 'intermediate', 'advanced'))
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

    FOREIGN KEY (requester_id) REFERENCES users(user_id) ON DELETE RESTRICT,
    FOREIGN KEY (recipient_id) REFERENCES users(user_id) ON DELETE RESTRICT,
    FOREIGN KEY (requested_skill_id) REFERENCES skills(skill_id) ON DELETE RESTRICT,
    FOREIGN KEY (offered_skill_id) REFERENCES skills(skill_id) ON DELETE RESTRICT,

    CHECK (requester_id <> recipient_id),
    CHECK (exchange_type IN ('DIRECT', 'CREDIT')),
    CHECK (request_status IN
        ('pending', 'accepted', 'rejected', 'cancelled', 'completed')),

    CHECK (
        (exchange_type = 'DIRECT'
         AND offered_skill_id IS NOT NULL
         AND credit_amount IS NULL)
        OR
        (exchange_type = 'CREDIT'
         AND offered_skill_id IS NULL
         AND credit_amount IS NOT NULL
         AND credit_amount > 0)
    )
);

CREATE TABLE credit_accounts (
    account_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id BIGINT NOT NULL UNIQUE,
    balance NUMERIC(10,2) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CHECK (balance >= 0)
);

CREATE TABLE credit_transactions (
    transaction_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    account_id BIGINT NOT NULL,
    request_id BIGINT,
    transaction_type VARCHAR(10) NOT NULL,
    amount NUMERIC(10,2) NOT NULL,
    transaction_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    description TEXT,
    FOREIGN KEY (account_id) REFERENCES credit_accounts(account_id)
        ON DELETE RESTRICT,
    FOREIGN KEY (request_id) REFERENCES exchange_requests(request_id)
        ON DELETE SET NULL,
    CHECK (transaction_type IN ('EARN', 'SPEND')),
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

    FOREIGN KEY (request_id) REFERENCES exchange_requests(request_id)
        ON DELETE CASCADE,
    FOREIGN KEY (teacher_id) REFERENCES users(user_id)
        ON DELETE RESTRICT,
    FOREIGN KEY (learner_id) REFERENCES users(user_id)
        ON DELETE RESTRICT,

    CHECK (teacher_id <> learner_id),
    CHECK (end_time > start_time),
    CHECK (session_status IN
        ('scheduled', 'completed', 'cancelled', 'rescheduled'))
);

CREATE TABLE conversations (
    conversation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id BIGINT NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (request_id) REFERENCES exchange_requests(request_id)
        ON DELETE CASCADE
);

CREATE TABLE messages (
    message_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    conversation_id BIGINT NOT NULL,
    sender_id BIGINT NOT NULL,
    message_text TEXT NOT NULL,
    sent_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    read_at TIMESTAMP,

    FOREIGN KEY (conversation_id) REFERENCES conversations(conversation_id)
        ON DELETE CASCADE,
    FOREIGN KEY (sender_id) REFERENCES users(user_id)
        ON DELETE RESTRICT,

    CHECK (length(trim(message_text)) > 0),
    CHECK (read_at IS NULL OR read_at >= sent_at)
);

CREATE TABLE reviews (
    review_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id BIGINT NOT NULL,
    reviewer_id BIGINT NOT NULL,
    reviewed_user_id BIGINT NOT NULL,
    rating SMALLINT NOT NULL,
    comment TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (request_id) REFERENCES exchange_requests(request_id)
        ON DELETE CASCADE,
    FOREIGN KEY (reviewer_id) REFERENCES users(user_id)
        ON DELETE RESTRICT,
    FOREIGN KEY (reviewed_user_id) REFERENCES users(user_id)
        ON DELETE RESTRICT,

    UNIQUE (request_id, reviewer_id),
    CHECK (rating BETWEEN 1 AND 5),
    CHECK (reviewer_id <> reviewed_user_id)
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
        RAISE EXCEPTION
            'Recipient does not offer the requested skill.';
    END IF;

    IF NEW.exchange_type = 'DIRECT'
       AND NOT EXISTS (
            SELECT 1
            FROM user_skills
            WHERE user_id = NEW.requester_id
              AND skill_id = NEW.offered_skill_id
       ) THEN
        RAISE EXCEPTION
            'Requester does not offer the skill proposed in return.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_exchange_request
BEFORE INSERT OR UPDATE ON exchange_requests
FOR EACH ROW
EXECUTE FUNCTION validate_exchange_request();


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
        RAISE EXCEPTION
            'A session can only be created for an accepted exchange request.';
    END IF;

    IF NOT (
        (NEW.teacher_id = req.requester_id
         AND NEW.learner_id = req.recipient_id)
        OR
        (NEW.teacher_id = req.recipient_id
         AND NEW.learner_id = req.requester_id)
    ) THEN
        RAISE EXCEPTION
            'Session teacher and learner must be the exchange participants.';
    END IF;

    IF req.exchange_type = 'CREDIT'
       AND NOT (
           NEW.teacher_id = req.recipient_id
           AND NEW.learner_id = req.requester_id
       ) THEN
        RAISE EXCEPTION
            'For a credit exchange, the recipient teaches the requester.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_session
BEFORE INSERT OR UPDATE ON sessions
FOR EACH ROW
EXECUTE FUNCTION validate_session();


CREATE FUNCTION validate_message_sender()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    req exchange_requests%ROWTYPE;
BEGIN

    SELECT er.* INTO req
    FROM conversations c
    JOIN exchange_requests er
        ON er.request_id = c.request_id
    WHERE c.conversation_id = NEW.conversation_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Conversation or related request does not exist.';
    END IF;

    IF NEW.sender_id NOT IN
       (req.requester_id, req.recipient_id) THEN
        RAISE EXCEPTION
            'Only participants in this exchange request can send messages.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_message_sender
BEFORE INSERT OR UPDATE ON messages
FOR EACH ROW
EXECUTE FUNCTION validate_message_sender();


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
        RAISE EXCEPTION
            'A review can only be submitted after the exchange is completed.';
    END IF;

    IF NOT (
        (NEW.reviewer_id = req.requester_id
         AND NEW.reviewed_user_id = req.recipient_id)
        OR
        (NEW.reviewer_id = req.recipient_id
         AND NEW.reviewed_user_id = req.requester_id)
    ) THEN
        RAISE EXCEPTION
            'Reviews must be between the two exchange participants.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_review
BEFORE INSERT OR UPDATE ON reviews
FOR EACH ROW
EXECUTE FUNCTION validate_review();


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
FOR EACH ROW
EXECUTE FUNCTION apply_credit_transaction();

-- Indexes

CREATE INDEX idx_user_skills_skill_id
ON user_skills(skill_id);

CREATE INDEX idx_wanted_skills_skill_id
ON wanted_skills(skill_id);

CREATE INDEX idx_exchange_requester
ON exchange_requests(requester_id);

CREATE INDEX idx_exchange_recipient
ON exchange_requests(recipient_id);

CREATE INDEX idx_exchange_status
ON exchange_requests(request_status);

CREATE INDEX idx_sessions_request_id
ON sessions(request_id);

CREATE INDEX idx_messages_conversation_id
ON messages(conversation_id);

CREATE INDEX idx_reviews_reviewed_user_id
ON reviews(reviewed_user_id);


-- View 1: User Credit Balances

CREATE VIEW vw_user_credit_balances AS
SELECT
    u.user_id,
    u.full_name,
    u.email,
    ca.account_id,
    ca.balance
FROM users u
JOIN credit_accounts ca
    ON ca.user_id = u.user_id;


-- View 2: Exchange Details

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
JOIN users requester
    ON requester.user_id = er.requester_id
JOIN users recipient
    ON recipient.user_id = er.recipient_id
JOIN skills requested
    ON requested.skill_id = er.requested_skill_id
LEFT JOIN skills offered
    ON offered.skill_id = er.offered_skill_id;


-- View 3: User Skill Matches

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
JOIN skills s
    ON s.skill_id = ws.skill_id
JOIN user_skills us
    ON us.skill_id = ws.skill_id
JOIN users learner
    ON learner.user_id = ws.user_id
JOIN users teacher
    ON teacher.user_id = us.user_id
WHERE ws.user_id <> us.user_id
  AND teacher.account_status = 'active'
  AND learner.account_status = 'active';

-- Password encryption

CREATE EXTENSION IF NOT EXISTS pgcrypto;


-- FR-01: Register User

CREATE OR REPLACE FUNCTION register_user(
    p_full_name VARCHAR(100),
    p_email VARCHAR(150),
    p_password TEXT,
    p_bio TEXT DEFAULT NULL,
    p_location VARCHAR(150) DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    new_user_id BIGINT;
BEGIN

    IF p_full_name IS NULL
       OR length(trim(p_full_name)) = 0 THEN
        RAISE EXCEPTION 'Full name is required.';
    END IF;

    IF p_email IS NULL
       OR length(trim(p_email)) = 0 THEN
        RAISE EXCEPTION 'Email is required.';
    END IF;

    IF p_password IS NULL
       OR length(p_password) = 0 THEN
        RAISE EXCEPTION 'Password is required.';
    END IF;

    INSERT INTO users (
        full_name, email, password_hash, bio, location
    )
    VALUES (
        trim(p_full_name),
        lower(trim(p_email)),
        crypt(p_password, gen_salt('bf')),
        p_bio,
        p_location
    )
    RETURNING user_id INTO new_user_id;

    INSERT INTO credit_accounts (user_id)
    VALUES (new_user_id);

    RETURN new_user_id;

END;
$$;


-- FR-02: Login User

CREATE OR REPLACE FUNCTION authenticate_user(
    p_email VARCHAR(150),
    p_password TEXT
)
RETURNS TABLE (
    user_id BIGINT,
    full_name VARCHAR(100)
)
LANGUAGE sql
STABLE
AS $$
    SELECT
        u.user_id,
        u.full_name
    FROM users u
    WHERE lower(u.email) = lower(trim(p_email))
      AND u.password_hash = crypt(p_password, u.password_hash)
      AND u.account_status = 'active';
$$;


-- FR-03: Update User Profile

CREATE OR REPLACE FUNCTION update_user_profile(
    p_user_id BIGINT,
    p_full_name VARCHAR(100),
    p_bio TEXT,
    p_location VARCHAR(150)
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN

    UPDATE users
    SET full_name = p_full_name,
        bio = p_bio,
        location = p_location
    WHERE user_id = p_user_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'User does not exist.';
    END IF;

END;
$$;


-- FR-06: Add User Skill

CREATE OR REPLACE FUNCTION add_user_skill(
    p_user_id BIGINT,
    p_skill_id BIGINT,
    p_proficiency_level VARCHAR(30),
    p_description TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN

    INSERT INTO user_skills (
        user_id,
        skill_id,
        proficiency_level,
        description
    )
    VALUES (
        p_user_id,
        p_skill_id,
        p_proficiency_level,
        p_description
    );

END;
$$;


-- FR-09: Update User Skill

CREATE OR REPLACE FUNCTION update_user_skill(
    p_user_id BIGINT,
    p_skill_id BIGINT,
    p_proficiency_level VARCHAR(30),
    p_description TEXT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN

    UPDATE user_skills
    SET proficiency_level = p_proficiency_level,
        description = p_description
    WHERE user_id = p_user_id
      AND skill_id = p_skill_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'User skill record does not exist.';
    END IF;

END;
$$;


-- FR-07: Set Wanted Skill

CREATE OR REPLACE FUNCTION set_wanted_skill(
    p_user_id BIGINT,
    p_skill_id BIGINT,
    p_desired_level VARCHAR(30) DEFAULT 'beginner'
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN

    INSERT INTO wanted_skills (
        user_id,
        skill_id,
        desired_level
    )
    VALUES (
        p_user_id,
        p_skill_id,
        p_desired_level
    )
    ON CONFLICT (user_id, skill_id)
    DO UPDATE SET
        desired_level = EXCLUDED.desired_level;

END;
$$;


-- FR-08: Add Skill

CREATE OR REPLACE FUNCTION add_skill(
    p_skill_name VARCHAR(100),
    p_category VARCHAR(100),
    p_description TEXT DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    new_skill_id BIGINT;
BEGIN

    INSERT INTO skills (
        skill_name,
        category,
        description
    )
    VALUES (
        trim(p_skill_name),
        trim(p_category),
        p_description
    )
    RETURNING skill_id INTO new_skill_id;

    RETURN new_skill_id;

END;
$$;


-- FR-09: Update Skill

CREATE OR REPLACE FUNCTION update_skill(
    p_skill_id BIGINT,
    p_skill_name VARCHAR(100),
    p_category VARCHAR(100),
    p_description TEXT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN

    UPDATE skills
    SET skill_name = p_skill_name,
        category = p_category,
        description = p_description
    WHERE skill_id = p_skill_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Skill does not exist.';
    END IF;

END;
$$;


-- FR-10: Search Skills

CREATE OR REPLACE FUNCTION search_skills(
    p_search_text TEXT
)
RETURNS TABLE (
    skill_id BIGINT,
    skill_name VARCHAR(100),
    category VARCHAR(100),
    description TEXT
)
LANGUAGE sql
STABLE
AS $$
    SELECT
        s.skill_id,
        s.skill_name,
        s.category,
        s.description
    FROM skills s
    WHERE s.skill_name ILIKE
          '%' || coalesce(p_search_text, '') || '%'
       OR s.category ILIKE
          '%' || coalesce(p_search_text, '') || '%'
    ORDER BY s.skill_name;
$$;


-- FR-11: Search Users

CREATE OR REPLACE FUNCTION search_users(
    p_search_text TEXT
)
RETURNS TABLE (
    user_id BIGINT,
    full_name VARCHAR(100),
    location VARCHAR(150),
    bio TEXT
)
LANGUAGE sql
STABLE
AS $$
    SELECT
        u.user_id,
        u.full_name,
        u.location,
        u.bio
    FROM users u
    WHERE u.account_status = 'active'
      AND (
          u.full_name ILIKE
              '%' || coalesce(p_search_text, '') || '%'
          OR
          u.location ILIKE
              '%' || coalesce(p_search_text, '') || '%'
      )
    ORDER BY u.full_name;
$$;


-- FR-12: Search Users Offering a Skill

CREATE OR REPLACE FUNCTION search_users_offering_skill(
    p_skill_id BIGINT
)
RETURNS TABLE (
    user_id BIGINT,
    full_name VARCHAR(100),
    proficiency_level VARCHAR(30),
    description TEXT
)
LANGUAGE sql
STABLE
AS $$
    SELECT
        u.user_id,
        u.full_name,
        us.proficiency_level,
        us.description
    FROM user_skills us
    JOIN users u
        ON u.user_id = us.user_id
    WHERE us.skill_id = p_skill_id
      AND u.account_status = 'active'
    ORDER BY u.full_name;
$$;


-- FR-13: Skill Matching
-- Already implemented in vw_user_skill_matches.


-- FR-14, FR-15, FR-16: Create Exchange Request

CREATE OR REPLACE FUNCTION create_exchange_request(
    p_requester_id BIGINT,
    p_recipient_id BIGINT,
    p_exchange_type VARCHAR(10),
    p_requested_skill_id BIGINT,
    p_offered_skill_id BIGINT DEFAULT NULL,
    p_credit_amount NUMERIC(10,2) DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    new_request_id BIGINT;
BEGIN

    INSERT INTO exchange_requests (
        requester_id,
        recipient_id,
        exchange_type,
        requested_skill_id,
        offered_skill_id,
        credit_amount
    )
    VALUES (
        p_requester_id,
        p_recipient_id,
        p_exchange_type,
        p_requested_skill_id,
        p_offered_skill_id,
        p_credit_amount
    )
    RETURNING request_id INTO new_request_id;

    RETURN new_request_id;

END;
$$;


-- FR-17, FR-19: Accept or Reject Exchange Request

CREATE OR REPLACE FUNCTION respond_to_exchange_request(
    p_request_id BIGINT,
    p_recipient_id BIGINT,
    p_decision VARCHAR(10)
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN

    IF p_decision NOT IN ('accept', 'reject') THEN
        RAISE EXCEPTION 'Decision must be accept or reject.';
    END IF;

    UPDATE exchange_requests
    SET request_status =
        CASE
            WHEN p_decision = 'accept' THEN 'accepted'
            ELSE 'rejected'
        END,
        updated_at = CURRENT_TIMESTAMP
    WHERE request_id = p_request_id
      AND recipient_id = p_recipient_id
      AND request_status = 'pending';

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Request not found, not pending, or user is not its recipient.';
    END IF;

END;
$$;


-- FR-18: Cancel Exchange Request

CREATE OR REPLACE FUNCTION cancel_exchange_request(
    p_request_id BIGINT,
    p_requester_id BIGINT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN

    UPDATE exchange_requests
    SET request_status = 'cancelled',
        updated_at = CURRENT_TIMESTAMP
    WHERE request_id = p_request_id
      AND requester_id = p_requester_id
      AND request_status = 'pending';

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Only the requester can cancel a pending request.';
    END IF;

END;
$$;
-- FR-21, FR-22, FR-23: Record Credit Transaction

CREATE OR REPLACE FUNCTION record_credit_transaction(
    p_user_id BIGINT,
    p_transaction_type VARCHAR(10),
    p_amount NUMERIC(10,2),
    p_request_id BIGINT DEFAULT NULL,
    p_description TEXT DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    target_account_id BIGINT;
    new_transaction_id BIGINT;
BEGIN

    SELECT account_id
    INTO target_account_id
    FROM credit_accounts
    WHERE user_id = p_user_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Credit account does not exist for this user.';
    END IF;

    INSERT INTO credit_transactions (
        account_id,
        request_id,
        transaction_type,
        amount,
        description
    )
    VALUES (
        target_account_id,
        p_request_id,
        p_transaction_type,
        p_amount,
        p_description
    )
    RETURNING transaction_id INTO new_transaction_id;

    RETURN new_transaction_id;

END;
$$;


-- FR-24: Check Available Credits

CREATE OR REPLACE FUNCTION has_sufficient_credits(
    p_user_id BIGINT,
    p_amount NUMERIC(10,2)
)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM credit_accounts ca
        WHERE ca.user_id = p_user_id
          AND p_amount > 0
          AND ca.balance >= p_amount
    );
$$;
-- FR-25, FR-26: Schedule Session

CREATE OR REPLACE FUNCTION schedule_session(
    p_request_id BIGINT,
    p_teacher_id BIGINT,
    p_learner_id BIGINT,
    p_start_time TIMESTAMP,
    p_end_time TIMESTAMP,
    p_meeting_details TEXT DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    new_session_id BIGINT;
BEGIN

    INSERT INTO sessions (
        request_id,
        teacher_id,
        learner_id,
        start_time,
        end_time,
        meeting_details
    )
    VALUES (
        p_request_id,
        p_teacher_id,
        p_learner_id,
        p_start_time,
        p_end_time,
        p_meeting_details
    )
    RETURNING session_id INTO new_session_id;

    RETURN new_session_id;

END;
$$;


-- FR-27, FR-28: Reschedule Session

CREATE OR REPLACE FUNCTION reschedule_session(
    p_session_id BIGINT,
    p_user_id BIGINT,
    p_new_start_time TIMESTAMP,
    p_new_end_time TIMESTAMP
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN

    UPDATE sessions
    SET start_time = p_new_start_time,
        end_time = p_new_end_time,
        session_status = 'rescheduled'
    WHERE session_id = p_session_id
      AND p_user_id IN (teacher_id, learner_id)
      AND session_status IN ('scheduled', 'rescheduled');

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Session not found, not eligible for rescheduling, or user is not a participant.';
    END IF;

END;
$$;


-- FR-27, FR-28: Cancel Session

CREATE OR REPLACE FUNCTION cancel_session(
    p_session_id BIGINT,
    p_user_id BIGINT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN

    UPDATE sessions
    SET session_status = 'cancelled'
    WHERE session_id = p_session_id
      AND p_user_id IN (teacher_id, learner_id)
      AND session_status IN ('scheduled', 'rescheduled');

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Session not found, not eligible for cancellation, or user is not a participant.';
    END IF;

END;
$$;
-- FR-29, FR-30, FR-31: Send Exchange Message

CREATE OR REPLACE FUNCTION send_exchange_message(
    p_request_id BIGINT,
    p_sender_id BIGINT,
    p_message_text TEXT
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    target_conversation_id BIGINT;
    new_message_id BIGINT;
BEGIN

    INSERT INTO conversations (request_id)
    VALUES (p_request_id)
    ON CONFLICT (request_id) DO NOTHING;

    SELECT conversation_id
    INTO target_conversation_id
    FROM conversations
    WHERE request_id = p_request_id;

    INSERT INTO messages (
        conversation_id,
        sender_id,
        message_text
    )
    VALUES (
        target_conversation_id,
        p_sender_id,
        p_message_text
    )
    RETURNING message_id INTO new_message_id;

    RETURN new_message_id;

END;
$$;

-- FR-32, FR-33, FR-34, FR-35: Submit Review

CREATE OR REPLACE FUNCTION submit_review(
    p_request_id BIGINT,
    p_reviewer_id BIGINT,
    p_reviewed_user_id BIGINT,
    p_rating SMALLINT,
    p_comment TEXT DEFAULT NULL
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    new_review_id BIGINT;
BEGIN

    INSERT INTO reviews (
        request_id,
        reviewer_id,
        reviewed_user_id,
        rating,
        comment
    )
    VALUES (
        p_request_id,
        p_reviewer_id,
        p_reviewed_user_id,
        p_rating,
        p_comment
    )
    RETURNING review_id INTO new_review_id;

    RETURN new_review_id;

END;
$$;

-- FR-38: User Exchange History

CREATE OR REPLACE VIEW vw_user_exchange_history AS

SELECT
    er.request_id,
    er.requester_id AS user_id,
    recipient.full_name AS other_participant,
    er.exchange_type,
    er.request_status,
    er.created_at,
    er.updated_at
FROM exchange_requests er
JOIN users recipient
    ON recipient.user_id = er.recipient_id

UNION ALL

SELECT
    er.request_id,
    er.recipient_id AS user_id,
    requester.full_name AS other_participant,
    er.exchange_type,
    er.request_status,
    er.created_at,
    er.updated_at
FROM exchange_requests er
JOIN users requester
    ON requester.user_id = er.requester_id;


-- User Session History

CREATE OR REPLACE VIEW vw_user_session_history AS
SELECT
    s.session_id,
    s.request_id,
    s.teacher_id,
    teacher.full_name AS teacher_name,
    s.learner_id,
    learner.full_name AS learner_name,
    s.start_time,
    s.end_time,
    s.session_status
FROM sessions s
JOIN users teacher
    ON teacher.user_id = s.teacher_id
JOIN users learner
    ON learner.user_id = s.learner_id;


-- Credit Transaction History

CREATE OR REPLACE VIEW vw_credit_transaction_history AS
SELECT
    ct.transaction_id,
    ca.user_id,
    ct.request_id,
    ct.transaction_type,
    ct.amount,
    ct.transaction_date,
    ct.description
FROM credit_transactions ct
JOIN credit_accounts ca
    ON ca.account_id = ct.account_id;

-- FR-36, FR-37: Data Integrity and Uniqueness

CREATE UNIQUE INDEX IF NOT EXISTS uq_users_email_lower
ON users (lower(email));

CREATE INDEX IF NOT EXISTS idx_users_full_name
ON users(full_name);

CREATE INDEX IF NOT EXISTS idx_skills_name
ON skills(skill_name);

CREATE INDEX IF NOT EXISTS idx_sessions_participants
ON sessions(teacher_id, learner_id);

CREATE INDEX IF NOT EXISTS idx_credit_transactions_account_date
ON credit_transactions(account_id, transaction_date);


COMMIT;
