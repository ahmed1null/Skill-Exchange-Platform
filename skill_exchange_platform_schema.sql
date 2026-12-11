/*
 Skill Exchange Platform
 SQL Server / SSMS

 IMPORTANT:
 - Run this script in a NEW, EMPTY database using SQL Server Management Studio.
 - Execute the complete script with F5; GO separators are supported by SSMS.
 - Do not rerun it in the same database because objects already exist.
 - Demo account password for all five sample users: Demo@123
*/

SET NOCOUNT ON;
GO

/* =========================================================
   1. TABLES
   ========================================================= */

CREATE TABLE dbo.Users (
    user_id BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    email_normalized AS LOWER(email) PERSISTED,
    password_hash VARCHAR(255) NOT NULL,
    bio VARCHAR(MAX) NULL,
    location VARCHAR(150) NULL,
    created_at DATETIME2(0) DEFAULT SYSDATETIME(),
    account_status VARCHAR(20) DEFAULT 'active',
    CONSTRAINT CK_Users_account_status
    CHECK (account_status IN ('active','inactive','suspended'))
);
GO

CREATE TABLE dbo.Skills (
    skill_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    skill_name VARCHAR(100) NOT NULL UNIQUE,
    category VARCHAR(100) NOT NULL,
    description VARCHAR(MAX) NULL
);
GO

CREATE TABLE dbo.User_Skills (
    user_id BIGINT NOT NULL,
    skill_id BIGINT NOT NULL,
    proficiency_level VARCHAR(30) NOT NULL,
    description VARCHAR(MAX) NULL,
    created_at DATETIME2(0) DEFAULT SYSDATETIME(),

    CONSTRAINT PK_User_Skills PRIMARY KEY (user_id, skill_id),

    CONSTRAINT FK_UserSkills_Users FOREIGN KEY (user_id)
        REFERENCES dbo.Users(user_id) ON DELETE CASCADE,

    CONSTRAINT FK_UserSkills_Skills FOREIGN KEY (skill_id)
        REFERENCES dbo.Skills(skill_id),

    CONSTRAINT CK_UserSkills_level CHECK
        (proficiency_level IN ('beginner','intermediate','advanced','expert'))
);
GO

CREATE TABLE dbo.Wanted_Skills (
    user_id BIGINT NOT NULL,
    skill_id BIGINT NOT NULL,
    desired_level VARCHAR(30) DEFAULT 'beginner',
    created_at DATETIME2(0) DEFAULT SYSDATETIME(),

    CONSTRAINT PK_Wanted_Skills PRIMARY KEY (user_id, skill_id),

    CONSTRAINT FK_WantedSkills_Users FOREIGN KEY (user_id)
        REFERENCES dbo.Users(user_id) ON DELETE CASCADE,

    CONSTRAINT FK_WantedSkills_Skills FOREIGN KEY (skill_id)
        REFERENCES dbo.Skills(skill_id),

    CONSTRAINT CK_WantedSkills_level CHECK
        (desired_level IN ('beginner','intermediate','advanced'))
);
GO

CREATE TABLE dbo.Exchange_Requests (
    request_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    requester_id BIGINT NOT NULL,
    recipient_id BIGINT NOT NULL,
    exchange_type VARCHAR(10) NOT NULL,
    requested_skill_id BIGINT NOT NULL,
    offered_skill_id BIGINT NULL,
    credit_amount DECIMAL(10,2) NULL,
    request_status VARCHAR(20) DEFAULT 'pending',
    created_at DATETIME2(0) DEFAULT SYSDATETIME(),
    updated_at DATETIME2(0) DEFAULT SYSDATETIME(),

    FOREIGN KEY (requester_id) REFERENCES dbo.Users(user_id),
    FOREIGN KEY (recipient_id) REFERENCES dbo.Users(user_id),
    FOREIGN KEY (requested_skill_id) REFERENCES dbo.Skills(skill_id),
    FOREIGN KEY (offered_skill_id) REFERENCES dbo.Skills(skill_id),

    CONSTRAINT CK_ExchangeRequests_different_users
        CHECK (requester_id <> recipient_id),

    CONSTRAINT CK_ExchangeRequests_type
        CHECK (exchange_type IN ('DIRECT','CREDIT')),

    CONSTRAINT CK_ExchangeRequests_status
        CHECK (request_status IN
        ('pending','accepted','rejected','cancelled','completed')),

    CONSTRAINT CK_ExchangeRequests_exchange_details CHECK (
        (exchange_type='DIRECT'
         AND offered_skill_id IS NOT NULL
         AND credit_amount IS NULL)
        OR
        (exchange_type='CREDIT'
         AND offered_skill_id IS NULL
         AND credit_amount IS NOT NULL
         AND credit_amount > 0)
    )
);
GO

CREATE TABLE dbo.Credit_Accounts (
    account_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    user_id BIGINT NOT NULL UNIQUE,
    balance DECIMAL(10,2) DEFAULT 0,
    created_at DATETIME2(0) DEFAULT SYSDATETIME(),
    updated_at DATETIME2(0) DEFAULT SYSDATETIME(),

    FOREIGN KEY (user_id) REFERENCES dbo.Users(user_id) ON DELETE CASCADE,

    CONSTRAINT CK_CreditAccounts_balance CHECK (balance >= 0)
);
GO

CREATE TABLE dbo.Credit_Transactions (
    transaction_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    account_id BIGINT NOT NULL,
    request_id BIGINT NULL,
    transaction_type VARCHAR(10) NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    transaction_date DATETIME2(0) DEFAULT SYSDATETIME(),
    description VARCHAR(MAX) NULL,

    FOREIGN KEY (account_id)
        REFERENCES dbo.Credit_Accounts(account_id),

    FOREIGN KEY (request_id)
        REFERENCES dbo.Exchange_Requests(request_id) ON DELETE SET NULL,

    CONSTRAINT CK_CreditTransactions_type
        CHECK (transaction_type IN ('EARN','SPEND')),

    CONSTRAINT CK_CreditTransactions_amount CHECK (amount > 0)
);
GO

CREATE TABLE dbo.Sessions (
    session_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    request_id BIGINT NOT NULL,
    teacher_id BIGINT NOT NULL,
    learner_id BIGINT NOT NULL,
    start_time DATETIME2(0) NOT NULL,
    end_time DATETIME2(0) NOT NULL,
    session_status VARCHAR(20) DEFAULT 'scheduled',
    meeting_details VARCHAR(MAX) NULL,
    created_at DATETIME2(0) DEFAULT SYSDATETIME(),

    FOREIGN KEY (request_id)
        REFERENCES dbo.Exchange_Requests(request_id) ON DELETE CASCADE,

    FOREIGN KEY (teacher_id) REFERENCES dbo.Users(user_id),
    FOREIGN KEY (learner_id) REFERENCES dbo.Users(user_id),

    CONSTRAINT CK_Sessions_different_users CHECK (teacher_id <> learner_id),
    CONSTRAINT CK_Sessions_time CHECK (end_time > start_time),

    CONSTRAINT CK_Sessions_status CHECK
        (session_status IN ('scheduled','completed','cancelled','rescheduled'))
);
GO

CREATE TABLE dbo.Conversations (
    conversation_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    request_id BIGINT NOT NULL UNIQUE,
    created_at DATETIME2(0) DEFAULT SYSDATETIME(),

    FOREIGN KEY (request_id)
        REFERENCES dbo.Exchange_Requests(request_id) ON DELETE CASCADE
);
GO

CREATE TABLE dbo.Messages (
    message_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    conversation_id BIGINT NOT NULL,
    sender_id BIGINT NOT NULL,
    message_text VARCHAR(MAX) NOT NULL,
    sent_at DATETIME2(0) DEFAULT SYSDATETIME(),
    read_at DATETIME2(0) NULL,

    FOREIGN KEY (conversation_id)
        REFERENCES dbo.Conversations(conversation_id) ON DELETE CASCADE,

    FOREIGN KEY (sender_id) REFERENCES dbo.Users(user_id),

    CONSTRAINT CK_Messages_not_empty
        CHECK (LEN(LTRIM(RTRIM(message_text))) > 0),

    CONSTRAINT CK_Messages_read_at
        CHECK (read_at IS NULL OR read_at >= sent_at)
);
GO

CREATE TABLE dbo.Reviews (
    review_id BIGINT IDENTITY(1,1) PRIMARY KEY,
    request_id BIGINT NOT NULL,
    reviewer_id BIGINT NOT NULL,
    reviewed_user_id BIGINT NOT NULL,
    rating SMALLINT NOT NULL,
    comment VARCHAR(MAX) NULL,
    created_at DATETIME2(0) DEFAULT SYSDATETIME(),

    FOREIGN KEY (request_id)
        REFERENCES dbo.Exchange_Requests(request_id) ON DELETE CASCADE,

    FOREIGN KEY (reviewer_id) REFERENCES dbo.Users(user_id),
    FOREIGN KEY (reviewed_user_id) REFERENCES dbo.Users(user_id),

    CONSTRAINT UQ_Reviews_request_reviewer
        UNIQUE (request_id, reviewer_id),

    CONSTRAINT CK_Reviews_rating CHECK (rating BETWEEN 1 AND 5),

    CONSTRAINT CK_Reviews_different_users
        CHECK (reviewer_id <> reviewed_user_id)
);
GO


/* =========================================================
   2. INDEXES
   ========================================================= */

CREATE INDEX IX_Users_account_status_name
    ON dbo.Users(account_status,full_name);
GO

CREATE INDEX IX_Skills_category
    ON dbo.Skills(category);
GO

CREATE INDEX IX_UserSkills_skill_user
    ON dbo.User_Skills(skill_id,user_id)
    INCLUDE (proficiency_level);
GO

CREATE INDEX IX_WantedSkills_skill_user
    ON dbo.Wanted_Skills(skill_id,user_id);
GO

CREATE INDEX IX_ExchangeRequests_requester_created
    ON dbo.Exchange_Requests(requester_id,created_at DESC);
GO

CREATE INDEX IX_ExchangeRequests_recipient_status
    ON dbo.Exchange_Requests(recipient_id,request_status,created_at DESC);
GO

CREATE INDEX IX_CreditTransactions_account_date
    ON dbo.Credit_Transactions(account_id,transaction_date DESC);
GO

CREATE INDEX IX_Sessions_teacher_start
    ON dbo.Sessions(teacher_id,start_time);
GO

CREATE INDEX IX_Sessions_learner_start
    ON dbo.Sessions(learner_id,start_time);
GO

CREATE INDEX IX_Messages_conversation_sent
    ON dbo.Messages(conversation_id,sent_at);
GO

CREATE INDEX IX_Reviews_reviewed_user
    ON dbo.Reviews(reviewed_user_id);
GO


/* =========================================================
   3. TRIGGERS
   ========================================================= */

/* Validate exchange requests */
CREATE TRIGGER dbo.trg_validate_exchange_request
ON dbo.Exchange_Requests
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        WHERE NOT EXISTS (
            SELECT 1
            FROM dbo.User_Skills us
            WHERE us.user_id=i.recipient_id
              AND us.skill_id=i.requested_skill_id
        )
    )
        THROW 51001, 'Recipient does not offer the requested skill.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        WHERE i.exchange_type='DIRECT'
          AND NOT EXISTS (
              SELECT 1
              FROM dbo.User_Skills us
              WHERE us.user_id=i.requester_id
                AND us.skill_id=i.offered_skill_id
          )
    )
        THROW 51002, 'Requester does not offer the skill proposed in return.', 1;
END;
GO


/* Validate sessions */
CREATE TRIGGER dbo.trg_validate_session
ON dbo.Sessions
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN dbo.Exchange_Requests er
            ON er.request_id=i.request_id
        WHERE er.request_id IS NULL
           OR er.request_status <> 'accepted'
    )
        THROW 51003, 'A session can only be created for an accepted exchange request.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.Exchange_Requests er
            ON er.request_id=i.request_id
        WHERE NOT (
            (i.teacher_id=er.requester_id AND i.learner_id=er.recipient_id)
            OR
            (i.teacher_id=er.recipient_id AND i.learner_id=er.requester_id)
        )
    )
        THROW 51004, 'Session participants must belong to the exchange.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.Exchange_Requests er
            ON er.request_id=i.request_id
        WHERE er.exchange_type='CREDIT'
          AND NOT (
              i.teacher_id=er.recipient_id
              AND i.learner_id=er.requester_id
          )
    )
        THROW 51005, 'For a credit exchange, the recipient teaches the requester.', 1;
END;
GO


/* Validate message sender */
CREATE TRIGGER dbo.trg_validate_message_sender
ON dbo.Messages
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN dbo.Conversations c
            ON c.conversation_id=i.conversation_id
        LEFT JOIN dbo.Exchange_Requests er
            ON er.request_id=c.request_id
        WHERE er.request_id IS NULL
           OR i.sender_id NOT IN (er.requester_id,er.recipient_id)
    )
        THROW 51006, 'Only participants can send messages.', 1;
END;
GO


/* Validate reviews */
CREATE TRIGGER dbo.trg_validate_review
ON dbo.Reviews
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN dbo.Exchange_Requests er
            ON er.request_id=i.request_id
        WHERE er.request_id IS NULL
           OR er.request_status <> 'completed'
    )
        THROW 51007, 'A review can only be submitted after completion.', 1;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.Exchange_Requests er
            ON er.request_id=i.request_id
        WHERE NOT (
            (i.reviewer_id=er.requester_id
             AND i.reviewed_user_id=er.recipient_id)
            OR
            (i.reviewer_id=er.recipient_id
             AND i.reviewed_user_id=er.requester_id)
        )
    )
        THROW 51008, 'Reviews must be between exchange participants.', 1;
END;
GO


/* Apply credit transactions to account balances.
   Aggregate all inserted rows to prevent multi-row overdrafts. */
CREATE TRIGGER dbo.trg_apply_credit_transaction
ON dbo.Credit_Transactions
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @changes TABLE
    (
        account_id BIGINT PRIMARY KEY,
        net_amount DECIMAL(38,2) NOT NULL
    );

    INSERT INTO @changes(account_id,net_amount)
    SELECT
        account_id,
        SUM(CASE
            WHEN transaction_type='EARN' THEN amount
            ELSE -amount
        END)
    FROM inserted
    GROUP BY account_id;

    /* Lock affected account rows while validating balances. */
    IF EXISTS
    (
        SELECT 1
        FROM dbo.Credit_Accounts ca WITH (UPDLOCK,HOLDLOCK)
        JOIN @changes ch ON ch.account_id=ca.account_id
        WHERE ca.balance + ch.net_amount < 0
    )
        THROW 51009, 'Insufficient credit balance.', 1;

    UPDATE ca
    SET ca.balance = ca.balance + ch.net_amount,
        ca.updated_at = SYSDATETIME()
    FROM dbo.Credit_Accounts ca
    JOIN @changes ch ON ch.account_id=ca.account_id;
END;
GO


/* =========================================================
   4. VIEWS
   ========================================================= */

/* Display users and their credit balances */
CREATE VIEW dbo.vw_user_credit_balances
AS
SELECT
    u.user_id,
    u.full_name,
    u.email,
    ca.account_id,
    ca.balance
FROM dbo.Users u
JOIN dbo.Credit_Accounts ca
    ON ca.user_id=u.user_id;
GO


/* Display complete exchange request information */
CREATE VIEW dbo.vw_exchange_details
AS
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
FROM dbo.Exchange_Requests er
JOIN dbo.Users requester
    ON requester.user_id=er.requester_id
JOIN dbo.Users recipient
    ON recipient.user_id=er.recipient_id
JOIN dbo.Skills requested
    ON requested.skill_id=er.requested_skill_id
LEFT JOIN dbo.Skills offered
    ON offered.skill_id=er.offered_skill_id;
GO


/* Find users who can teach skills wanted by other users */
CREATE VIEW dbo.vw_user_skill_matches
AS
SELECT
    ws.user_id AS learner_id,
    learner.full_name AS learner_name,
    ws.skill_id,
    s.skill_name,
    us.user_id AS teacher_id,
    teacher.full_name AS teacher_name,
    us.proficiency_level
FROM dbo.Wanted_Skills ws
JOIN dbo.Skills s
    ON s.skill_id=ws.skill_id
JOIN dbo.User_Skills us
    ON us.skill_id=ws.skill_id
JOIN dbo.Users learner
    ON learner.user_id=ws.user_id
JOIN dbo.Users teacher
    ON teacher.user_id=us.user_id
WHERE ws.user_id<>us.user_id
  AND teacher.account_status='active'
  AND learner.account_status='active';
GO


/* Display exchange history for each participant */
CREATE VIEW dbo.vw_user_exchange_history
AS
SELECT
    er.request_id,
    er.requester_id AS user_id,
    recipient.full_name AS other_participant,
    er.exchange_type,
    er.request_status,
    er.created_at,
    er.updated_at
FROM dbo.Exchange_Requests er
JOIN dbo.Users recipient
    ON recipient.user_id=er.recipient_id

UNION ALL

SELECT
    er.request_id,
    er.recipient_id AS user_id,
    requester.full_name AS other_participant,
    er.exchange_type,
    er.request_status,
    er.created_at,
    er.updated_at
FROM dbo.Exchange_Requests er
JOIN dbo.Users requester
    ON requester.user_id=er.requester_id;
GO


/* Display session history */
CREATE VIEW dbo.vw_user_session_history
AS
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
FROM dbo.Sessions s
JOIN dbo.Users teacher
    ON teacher.user_id=s.teacher_id
JOIN dbo.Users learner
    ON learner.user_id=s.learner_id;
GO


/* Display credit transactions */
CREATE VIEW dbo.vw_credit_transaction_history
AS
SELECT
    ct.transaction_id,
    ca.user_id,
    ct.request_id,
    ct.transaction_type,
    ct.amount,
    ct.transaction_date,
    ct.description
FROM dbo.Credit_Transactions ct
JOIN dbo.Credit_Accounts ca
    ON ca.account_id=ct.account_id;
GO


/* =========================================================
   5. FUNCTION
   ========================================================= */

CREATE FUNCTION dbo.has_sufficient_credits
(
    @p_user_id BIGINT,
    @p_amount DECIMAL(10,2)
)
RETURNS BIT
AS
BEGIN
    DECLARE @result BIT = 0;

    IF EXISTS (
        SELECT 1
        FROM dbo.Credit_Accounts
        WHERE user_id=@p_user_id
          AND @p_amount>0
          AND balance>=@p_amount
    )
        SET @result=1;

    RETURN @result;
END;
GO


/* =========================================================
   6. STORED PROCEDURES
   ========================================================= */

/* FR-01: Register user */
CREATE PROCEDURE dbo.register_user
    @p_full_name VARCHAR(100),
    @p_email VARCHAR(150),
    @p_password VARCHAR(4000),
    @p_bio VARCHAR(MAX)=NULL,
    @p_location VARCHAR(150)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @p_full_name IS NULL OR LEN(LTRIM(RTRIM(@p_full_name)))=0
        THROW 51101, 'Full name is required.', 1;

    IF @p_email IS NULL OR LEN(LTRIM(RTRIM(@p_email)))=0
        THROW 51102, 'Email is required.', 1;

    IF @p_password IS NULL OR LEN(@p_password)=0
        THROW 51103, 'Password is required.', 1;

    IF EXISTS (
        SELECT 1
        FROM dbo.Users
        WHERE LOWER(email)=LOWER(LTRIM(RTRIM(@p_email)))
    )
        THROW 51104, 'Email already exists.', 1;

    DECLARE @salt VARCHAR(36)=CONVERT(VARCHAR(36),NEWID());

    DECLARE @hash VARBINARY(32)=HASHBYTES(
        'SHA2_256',
        CONVERT(VARBINARY(MAX),@salt + @p_password)
    );

    DECLARE @new_user_id BIGINT;

    BEGIN TRANSACTION;

    INSERT INTO dbo.Users
        (full_name,email,password_hash,bio,location)
    VALUES
        (
            LTRIM(RTRIM(@p_full_name)),
            LOWER(LTRIM(RTRIM(@p_email))),
            @salt + ':' + CONVERT(VARCHAR(64),@hash,2),
            @p_bio,
            @p_location
        );

    SET @new_user_id=SCOPE_IDENTITY();

    INSERT INTO dbo.Credit_Accounts(user_id)
    VALUES(@new_user_id);

    COMMIT TRANSACTION;

    SELECT @new_user_id AS user_id;
END;
GO


/* FR-02: Login user */
CREATE PROCEDURE dbo.authenticate_user
    @p_email VARCHAR(150),
    @p_password VARCHAR(4000)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        u.user_id,
        u.full_name
    FROM dbo.Users u
    CROSS APPLY (
        SELECT CHARINDEX(':',u.password_hash) AS separator_position
    ) p
    CROSS APPLY (
        SELECT
            SUBSTRING(u.password_hash,1,p.separator_position-1) AS salt,
            SUBSTRING(u.password_hash,p.separator_position+1,4000) AS saved_hash
    ) h
    WHERE LOWER(u.email)=LOWER(LTRIM(RTRIM(@p_email)))
      AND u.account_status='active'
      AND h.saved_hash=CONVERT(
          VARCHAR(64),
          HASHBYTES(
              'SHA2_256',
              CONVERT(VARBINARY(MAX),h.salt + @p_password)
          ),
          2
      );
END;
GO


/* FR-03: Update user profile */
CREATE PROCEDURE dbo.update_user_profile
    @p_user_id BIGINT,
    @p_full_name VARCHAR(100),
    @p_bio VARCHAR(MAX),
    @p_location VARCHAR(150)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Users
    SET full_name=@p_full_name,
        bio=@p_bio,
        location=@p_location
    WHERE user_id=@p_user_id;

    IF @@ROWCOUNT=0
        THROW 51105, 'User does not exist.', 1;
END;
GO


/* FR-06: Add user skill */
CREATE PROCEDURE dbo.add_user_skill
    @p_user_id BIGINT,
    @p_skill_id BIGINT,
    @p_proficiency_level VARCHAR(30),
    @p_description VARCHAR(MAX)=NULL
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.User_Skills
        (user_id,skill_id,proficiency_level,description)
    VALUES
        (@p_user_id,@p_skill_id,@p_proficiency_level,@p_description);
END;
GO


/* FR-09: Update user skill */
CREATE PROCEDURE dbo.update_user_skill
    @p_user_id BIGINT,
    @p_skill_id BIGINT,
    @p_proficiency_level VARCHAR(30),
    @p_description VARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.User_Skills
    SET proficiency_level=@p_proficiency_level,
        description=@p_description
    WHERE user_id=@p_user_id
      AND skill_id=@p_skill_id;

    IF @@ROWCOUNT=0
        THROW 51106, 'User skill record does not exist.', 1;
END;
GO


/* FR-07: Set wanted skill */
CREATE PROCEDURE dbo.set_wanted_skill
    @p_user_id BIGINT,
    @p_skill_id BIGINT,
    @p_desired_level VARCHAR(30)='beginner'
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM dbo.Wanted_Skills
        WHERE user_id=@p_user_id
          AND skill_id=@p_skill_id
    )
        UPDATE dbo.Wanted_Skills
        SET desired_level=@p_desired_level
        WHERE user_id=@p_user_id
          AND skill_id=@p_skill_id;
    ELSE
        INSERT INTO dbo.Wanted_Skills
            (user_id,skill_id,desired_level)
        VALUES
            (@p_user_id,@p_skill_id,@p_desired_level);
END;
GO


/* FR-08: Add skill */
CREATE PROCEDURE dbo.add_skill
    @p_skill_name VARCHAR(100),
    @p_category VARCHAR(100),
    @p_description VARCHAR(MAX)=NULL
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Skills
        (skill_name,category,description)
    VALUES
        (
            LTRIM(RTRIM(@p_skill_name)),
            LTRIM(RTRIM(@p_category)),
            @p_description
        );

    SELECT CONVERT(BIGINT,SCOPE_IDENTITY()) AS skill_id;
END;
GO


/* FR-09: Update skill */
CREATE PROCEDURE dbo.update_skill
    @p_skill_id BIGINT,
    @p_skill_name VARCHAR(100),
    @p_category VARCHAR(100),
    @p_description VARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Skills
    SET skill_name=@p_skill_name,
        category=@p_category,
        description=@p_description
    WHERE skill_id=@p_skill_id;

    IF @@ROWCOUNT=0
        THROW 51107, 'Skill does not exist.', 1;
END;
GO


/* FR-10: Search skills */
CREATE PROCEDURE dbo.search_skills
    @p_search_text VARCHAR(4000)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        skill_id,
        skill_name,
        category,
        description
    FROM dbo.Skills
    WHERE skill_name LIKE '%' + COALESCE(@p_search_text,'') + '%'
       OR category LIKE '%' + COALESCE(@p_search_text,'') + '%'
    ORDER BY skill_name;
END;
GO


/* FR-11: Search users */
CREATE PROCEDURE dbo.search_users
    @p_search_text VARCHAR(4000)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        user_id,
        full_name,
        location,
        bio
    FROM dbo.Users
    WHERE account_status='active'
      AND (
          full_name LIKE '%' + COALESCE(@p_search_text,'') + '%'
          OR location LIKE '%' + COALESCE(@p_search_text,'') + '%'
      )
    ORDER BY full_name;
END;
GO


/* FR-12: Search users offering a skill */
CREATE PROCEDURE dbo.search_users_offering_skill
    @p_skill_id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        u.user_id,
        u.full_name,
        us.proficiency_level,
        us.description
    FROM dbo.User_Skills us
    JOIN dbo.Users u
        ON u.user_id=us.user_id
    WHERE us.skill_id=@p_skill_id
      AND u.account_status='active'
    ORDER BY u.full_name;
END;
GO


/* FR-13: Skill matching is implemented in vw_user_skill_matches. */


/* FR-14, FR-15, FR-16: Create exchange request */
CREATE PROCEDURE dbo.create_exchange_request
    @p_requester_id BIGINT,
    @p_recipient_id BIGINT,
    @p_exchange_type VARCHAR(10),
    @p_requested_skill_id BIGINT,
    @p_offered_skill_id BIGINT=NULL,
    @p_credit_amount DECIMAL(10,2)=NULL
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Exchange_Requests
        (requester_id,recipient_id,exchange_type,
         requested_skill_id,offered_skill_id,credit_amount)
    VALUES
        (@p_requester_id,@p_recipient_id,@p_exchange_type,
         @p_requested_skill_id,@p_offered_skill_id,@p_credit_amount);

    SELECT CONVERT(BIGINT,SCOPE_IDENTITY()) AS request_id;
END;
GO


/* FR-17, FR-19: Accept or reject exchange request */
CREATE PROCEDURE dbo.respond_to_exchange_request
    @p_request_id BIGINT,
    @p_recipient_id BIGINT,
    @p_decision VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;

    IF @p_decision NOT IN ('accept','reject')
        THROW 51108, 'Decision must be accept or reject.', 1;

    UPDATE dbo.Exchange_Requests
    SET request_status =
        CASE WHEN @p_decision='accept'
             THEN 'accepted'
             ELSE 'rejected'
        END,
        updated_at=SYSDATETIME()
    WHERE request_id=@p_request_id
      AND recipient_id=@p_recipient_id
      AND request_status='pending';

    IF @@ROWCOUNT=0
        THROW 51109, 'Request not found, not pending, or user is not its recipient.', 1;
END;
GO


/* FR-18: Cancel exchange request */
CREATE PROCEDURE dbo.cancel_exchange_request
    @p_request_id BIGINT,
    @p_requester_id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Exchange_Requests
    SET request_status='cancelled',
        updated_at=SYSDATETIME()
    WHERE request_id=@p_request_id
      AND requester_id=@p_requester_id
      AND request_status='pending';

    IF @@ROWCOUNT=0
        THROW 51110, 'Only the requester can cancel a pending request.', 1;
END;
GO


/* FR-21, FR-22, FR-23: Record credit transaction */
CREATE PROCEDURE dbo.record_credit_transaction
    @p_user_id BIGINT,
    @p_transaction_type VARCHAR(10),
    @p_amount DECIMAL(10,2),
    @p_request_id BIGINT=NULL,
    @p_description VARCHAR(MAX)=NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @target_account_id BIGINT;

    SELECT @target_account_id=account_id
    FROM dbo.Credit_Accounts
    WHERE user_id=@p_user_id;

    IF @target_account_id IS NULL
        THROW 51111, 'Credit account does not exist for this user.', 1;

    INSERT INTO dbo.Credit_Transactions
        (account_id,request_id,transaction_type,amount,description)
    VALUES
        (@target_account_id,@p_request_id,
         @p_transaction_type,@p_amount,@p_description);

    SELECT CONVERT(BIGINT,SCOPE_IDENTITY()) AS transaction_id;
END;
GO


/* FR-24: Check available credits */
CREATE PROCEDURE dbo.check_available_credits
    @p_user_id BIGINT,
    @p_amount DECIMAL(10,2)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT dbo.has_sufficient_credits(@p_user_id,@p_amount)
        AS has_sufficient_credits;
END;
GO


/* FR-25, FR-26: Schedule session */
CREATE PROCEDURE dbo.schedule_session
    @p_request_id BIGINT,
    @p_teacher_id BIGINT,
    @p_learner_id BIGINT,
    @p_start_time DATETIME2(0),
    @p_end_time DATETIME2(0),
    @p_meeting_details VARCHAR(MAX)=NULL
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Sessions
        (request_id,teacher_id,learner_id,start_time,
         end_time,meeting_details)
    VALUES
        (@p_request_id,@p_teacher_id,@p_learner_id,
         @p_start_time,@p_end_time,@p_meeting_details);

    SELECT CONVERT(BIGINT,SCOPE_IDENTITY()) AS session_id;
END;
GO


/* FR-27, FR-28: Reschedule session */
CREATE PROCEDURE dbo.reschedule_session
    @p_session_id BIGINT,
    @p_user_id BIGINT,
    @p_new_start_time DATETIME2(0),
    @p_new_end_time DATETIME2(0)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Sessions
    SET start_time=@p_new_start_time,
        end_time=@p_new_end_time,
        session_status='rescheduled'
    WHERE session_id=@p_session_id
      AND @p_user_id IN (teacher_id,learner_id)
      AND session_status IN ('scheduled','rescheduled');

    IF @@ROWCOUNT=0
        THROW 51112, 'Session not found, not eligible for rescheduling, or user is not a participant.', 1;
END;
GO


/* FR-27, FR-28: Cancel session */
CREATE PROCEDURE dbo.cancel_session
    @p_session_id BIGINT,
    @p_user_id BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.Sessions
    SET session_status='cancelled'
    WHERE session_id=@p_session_id
      AND @p_user_id IN (teacher_id,learner_id)
      AND session_status IN ('scheduled','rescheduled');

    IF @@ROWCOUNT=0
        THROW 51113, 'Session not found, not eligible for cancellation, or user is not a participant.', 1;
END;
GO


/* FR-29, FR-30, FR-31: Send exchange message */
CREATE PROCEDURE dbo.send_exchange_message
    @p_request_id BIGINT,
    @p_sender_id BIGINT,
    @p_message_text VARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @conversation_id BIGINT,
            @new_message_id BIGINT;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @conversation_id=conversation_id
        FROM dbo.Conversations WITH (UPDLOCK,HOLDLOCK)
        WHERE request_id=@p_request_id;

        IF @conversation_id IS NULL
        BEGIN
            INSERT INTO dbo.Conversations(request_id)
            VALUES(@p_request_id);

            SET @conversation_id=CONVERT(BIGINT,SCOPE_IDENTITY());
        END;

        INSERT INTO dbo.Messages
            (conversation_id,sender_id,message_text)
        VALUES
            (@conversation_id,@p_sender_id,@p_message_text);

        SET @new_message_id=CONVERT(BIGINT,SCOPE_IDENTITY());

        COMMIT TRANSACTION;

        SELECT @new_message_id AS message_id;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH;
END;
GO


/* FR-32, FR-33, FR-34, FR-35: Submit review */
CREATE PROCEDURE dbo.submit_review
    @p_request_id BIGINT,
    @p_reviewer_id BIGINT,
    @p_reviewed_user_id BIGINT,
    @p_rating SMALLINT,
    @p_comment VARCHAR(MAX)=NULL
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.Reviews
        (request_id,reviewer_id,reviewed_user_id,rating,comment)
    VALUES
        (@p_request_id,@p_reviewer_id,
         @p_reviewed_user_id,@p_rating,@p_comment);

    SELECT CONVERT(BIGINT,SCOPE_IDENTITY()) AS review_id;
END;
GO


/* Verify created objects */
SELECT 'Tables' AS object_type, COUNT(*) AS object_count
FROM sys.tables
WHERE schema_id=SCHEMA_ID('dbo')

UNION ALL

SELECT 'Views', COUNT(*)
FROM sys.views
WHERE schema_id=SCHEMA_ID('dbo')

UNION ALL

SELECT 'Stored Procedures', COUNT(*)
FROM sys.procedures
WHERE schema_id=SCHEMA_ID('dbo')

UNION ALL

SELECT 'Functions', COUNT(*)
FROM sys.objects
WHERE schema_id=SCHEMA_ID('dbo')
AND type IN ('FN','IF','TF');
GO


/* =========================================================
   7. SAMPLE DATA
   ========================================================= */

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

IF EXISTS (SELECT 1 FROM dbo.Users)
    THROW 51200, 'Sample data was not inserted because dbo.Users is not empty.', 1;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    /* 7.1 Users */
    INSERT INTO dbo.Users
        (full_name,email,password_hash,bio,location)
    VALUES
    ('Ahmed Khaled','ahmed@example.com',
     'DEMO_PASSWORD_HASH_WILL_BE_SET_BELOW',
     'Interested in programming and databases.','Giza, Egypt'),

    ('Sara Mohamed','sara@example.com',
     'DEMO_PASSWORD_HASH_WILL_BE_SET_BELOW',
     'Software developer who enjoys teaching Python.','Cairo, Egypt'),

    ('Omar Ali','omar@example.com',
     'DEMO_PASSWORD_HASH_WILL_BE_SET_BELOW',
     'UI/UX designer learning database development.','Alexandria, Egypt'),

    ('Mona Hassan','mona@example.com',
     'DEMO_PASSWORD_HASH_WILL_BE_SET_BELOW',
     'Data enthusiast and Excel user.','Giza, Egypt'),

    ('Youssef Adel','youssef@example.com',
     'DEMO_PASSWORD_HASH_WILL_BE_SET_BELOW',
     'Interested in languages and mobile apps.','Cairo, Egypt');

    /* Demo login password for all five users: Demo@123 */
    UPDATE dbo.Users
    SET password_hash = 'SKILL_EXCHANGE_DEMO_SALT:' +
        CONVERT(VARCHAR(64),
            HASHBYTES('SHA2_256',
                CONVERT(VARBINARY(MAX),
                    'SKILL_EXCHANGE_DEMO_SALT' + 'Demo@123')),
            2);

    /* 7.2 Skills */
    INSERT INTO dbo.Skills
        (skill_name,category,description)
    VALUES
    ('C++','Programming','C++ fundamentals and problem solving.'),
    ('Python','Programming','Python programming and scripting.'),
    ('SQL','Database','SQL queries and database design.'),
    ('Flutter','Mobile Development','Cross-platform mobile applications.'),
    ('UI/UX Design','Design','User interface and user experience design.'),
    ('Graphic Design','Design','Creating visual designs and graphics.'),
    ('Microsoft Excel','Productivity','Spreadsheets, formulas, and reports.'),
    ('English','Languages','English conversation and writing.');


    /* 7.3 Skills users can teach */
    INSERT INTO dbo.User_Skills
        (user_id,skill_id,proficiency_level,description)
    VALUES
    (1,1,'intermediate','Can teach C++ basics.'),
    (1,3,'beginner','Can explain basic SQL queries.'),
    (2,2,'advanced','Can teach Python.'),
    (2,4,'intermediate','Can help build Flutter interfaces.'),
    (3,5,'advanced','Can teach UI/UX design.'),
    (3,6,'intermediate','Can teach graphic design.'),
    (4,3,'intermediate','Can teach SQL joins.'),
    (4,7,'advanced','Can teach Excel formulas.'),
    (5,8,'advanced','Can teach English.'),
    (5,1,'beginner','Can help beginners learn C++.');


    /* 7.4 Skills users want to learn */
    INSERT INTO dbo.Wanted_Skills
        (user_id,skill_id,desired_level)
    VALUES
    (1,2,'beginner'),
    (1,4,'beginner'),
    (2,1,'intermediate'),
    (2,3,'beginner'),
    (3,3,'intermediate'),
    (3,8,'beginner'),
    (4,5,'beginner'),
    (4,2,'intermediate'),
    (5,4,'beginner'),
    (5,6,'beginner');


    /* 7.5 Exchange requests */

    -- Direct exchange
    INSERT INTO dbo.Exchange_Requests
        (requester_id,recipient_id,exchange_type,
         requested_skill_id,offered_skill_id,request_status)
    VALUES
        (1,2,'DIRECT',2,1,'accepted');

    -- Credit exchange
    INSERT INTO dbo.Exchange_Requests
        (requester_id,recipient_id,exchange_type,
         requested_skill_id,offered_skill_id,
         credit_amount,request_status)
    VALUES
        (3,4,'CREDIT',3,NULL,20.00,'accepted');

    -- Completed exchange
    INSERT INTO dbo.Exchange_Requests
        (requester_id,recipient_id,exchange_type,
         requested_skill_id,offered_skill_id,request_status)
    VALUES
        (5,3,'DIRECT',5,8,'completed');

    -- Pending exchange
    INSERT INTO dbo.Exchange_Requests
        (requester_id,recipient_id,exchange_type,
         requested_skill_id,offered_skill_id,request_status)
    VALUES
        (1,5,'DIRECT',8,1,'pending');


    /* 7.6 Credit accounts */
    INSERT INTO dbo.Credit_Accounts(user_id,balance)
    VALUES
    (1,0),(2,0),(3,0),(4,0),(5,0);

    -- Initial credits
    INSERT INTO dbo.Credit_Transactions
        (account_id,transaction_type,amount,description)
    SELECT
        account_id,
        'EARN',
        100.00,
        'Initial demo credits'
    FROM dbo.Credit_Accounts;

    -- Spend credits
    INSERT INTO dbo.Credit_Transactions
        (account_id,request_id,transaction_type,amount,description)
    SELECT
        account_id,
        2,
        'SPEND',
        20.00,
        'Credits used for SQL learning exchange'
    FROM dbo.Credit_Accounts
    WHERE user_id=3;


    /* 7.7 Sessions */
    INSERT INTO dbo.Sessions
        (request_id,teacher_id,learner_id,
         start_time,end_time,session_status,meeting_details)
    VALUES
    (1,2,1,
     '2026-12-15T16:00:00',
     '2026-12-15T17:00:00',
     'scheduled','Online session: Python basics.'),

    (2,4,3,
     '2026-12-16T18:00:00',
     '2026-12-16T19:00:00',
     'scheduled','Online session: SQL joins.');


    /* 7.8 Conversations */
    INSERT INTO dbo.Conversations(request_id)
    VALUES (1),(2),(4);


    /* 7.9 Chat messages */
    INSERT INTO dbo.Messages
        (conversation_id,sender_id,message_text,sent_at,read_at)
    SELECT
        conversation_id,
        1,
        'Hi Sara, I want to learn Python and can help with C++.',
        '2026-12-10T10:00:00',
        '2026-12-10T10:05:00'
    FROM dbo.Conversations
    WHERE request_id=1;

    INSERT INTO dbo.Messages
        (conversation_id,sender_id,message_text,sent_at)
    SELECT
        conversation_id,
        2,
        'That sounds good. Let us schedule our first session.',
        '2026-12-10T10:10:00'
    FROM dbo.Conversations
    WHERE request_id=1;

    INSERT INTO dbo.Messages
        (conversation_id,sender_id,message_text,sent_at)
    SELECT
        conversation_id,
        3,
        'I would like to learn SQL using credits.',
        '2026-12-10T11:00:00'
    FROM dbo.Conversations
    WHERE request_id=2;

    INSERT INTO dbo.Messages
        (conversation_id,sender_id,message_text,sent_at)
    SELECT
        conversation_id,
        4,
        'Your request is accepted. We can start with SQL joins.',
        '2026-12-10T11:15:00'
    FROM dbo.Conversations
    WHERE request_id=2;


    /* 7.10 Reviews */
    INSERT INTO dbo.Reviews
        (request_id,reviewer_id,reviewed_user_id,rating,comment)
    VALUES
    (3,5,3,5,'Very helpful design session.'),
    (3,3,5,4,'Great exchange and good communication.');

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    THROW;
END CATCH;
GO


/* =========================================================
   8. DISPLAY ALL TABLE DATA
   ========================================================= */

SELECT * FROM dbo.Users ORDER BY user_id;
SELECT * FROM dbo.Skills ORDER BY skill_id;
SELECT * FROM dbo.User_Skills ORDER BY user_id,skill_id;
SELECT * FROM dbo.Wanted_Skills ORDER BY user_id,skill_id;
SELECT * FROM dbo.Exchange_Requests ORDER BY request_id;
SELECT * FROM dbo.Credit_Accounts ORDER BY user_id;
SELECT * FROM dbo.Credit_Transactions ORDER BY transaction_id;
SELECT * FROM dbo.Sessions ORDER BY session_id;
SELECT * FROM dbo.Conversations ORDER BY conversation_id;
SELECT * FROM dbo.Messages ORDER BY message_id;
SELECT * FROM dbo.Reviews ORDER BY review_id;
GO


/* =========================================================
   9. REPORTS AND TEST QUERIES
   ========================================================= */

-- 1. Available teacher/learner matches
SELECT *
FROM dbo.vw_user_skill_matches
ORDER BY skill_name,learner_name;
GO

-- 2. Exchange request report
SELECT *
FROM dbo.vw_exchange_details
ORDER BY request_id;
GO

-- 3. Credit balance report
SELECT *
FROM dbo.vw_user_credit_balances
ORDER BY user_id;
GO

-- 4. Sessions with participant names
SELECT *
FROM dbo.vw_user_session_history
ORDER BY start_time;
GO

-- 5. Full chat history with sender names
SELECT
    c.request_id,
    u.full_name AS sender_name,
    m.message_text,
    m.sent_at,
    m.read_at
FROM dbo.Messages m
JOIN dbo.Conversations c
    ON c.conversation_id=m.conversation_id
JOIN dbo.Users u
    ON u.user_id=m.sender_id
ORDER BY m.sent_at;
GO

-- 6. Average rating received by each user
SELECT
    u.user_id,
    u.full_name,
    CAST(
        AVG(CAST(r.rating AS DECIMAL(4,2)))
        AS DECIMAL(4,2)
    ) AS average_rating,
    COUNT(r.review_id) AS reviews_count
FROM dbo.Users u
LEFT JOIN dbo.Reviews r
    ON r.reviewed_user_id=u.user_id
GROUP BY u.user_id,u.full_name
ORDER BY u.user_id;
GO
