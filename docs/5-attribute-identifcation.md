# 5. Attribute Identification

## 5.1 User Entity
- user_id (Primary Key)
- full_name
- email (Unique)
- password_hash
- bio
- location
- created_at
- account_status

## 5.2 Skill Entity
- skill_id (Primary Key)
- skill_name
- category
- description

## 5.3 UserSkill Entity
- user_id (Primary Key, Foreign Key)
- skill_id (Primary Key, Foreign Key)
- proficiency_level
- description
- created_at

## 5.4 WantedSkill Entity
- user_id (Primary Key, Foreign Key)
- skill_id (Primary Key, Foreign Key)
- desired_level
- created_at

## 5.5 ExchangeRequest Entity
- request_id (Primary Key)
- requester_id (Foreign Key)
- recipient_id (Foreign Key)
- exchange_type
- requested_skill_id (Foreign Key)
- offered_skill_id (Foreign Key, Optional for credit exchanges)
- credit_amount (Optional for direct exchanges)
- request_status
- created_at
- updated_at

## 5.6 CreditAccount Entity
- account_id (Primary Key)
- user_id (Foreign Key, Unique)
- balance
- created_at
- updated_at

## 5.7 CreditTransaction Entity
- transaction_id (Primary Key)
- account_id (Foreign Key)
- request_id (Foreign Key, Optional)
- transaction_type
- amount
- transaction_date
- description

## 5.8 Session Entity
- session_id (Primary Key)
- request_id (Foreign Key)
- start_time
- end_time
- session_status
- meeting_details
- created_at

## 5.9 Conversation Entity
- conversation_id (Primary Key)
- request_id (Foreign Key, Unique)
- created_at

## 5.10 Message Entity
- message_id (Primary Key)
- conversation_id (Foreign Key)
- sender_id (Foreign Key)
- message_text
- sent_at
- read_at

## 5.11 Review Entity
- review_id (Primary Key)
- request_id (Foreign Key)
- reviewer_id (Foreign Key)
- reviewed_user_id (Foreign Key)
- rating
- comment
- created_at

## 5.12 Notes
- Primary Keys uniquely identify records.
- Foreign Keys connect related entities.
- Email addresses must be unique.
- Rating values must be between 1 and 5.
- Credit amounts must be positive.
- The exchange type determines which optional attributes are required.
- Composite Primary Keys are used in UserSkill and WantedSkill.