# 4. Entity Identification

## 4.1 Introduction
Entity Identification is the process of identifying the main objects that the database needs to store information about.

The following entities are proposed for the Skill Exchange Platform.

## 4.2 Main Entities

### 1. User
Stores information about platform users, including their personal details and account information.

### 2. Skill
Stores the available skills that users can teach or want to learn.

### 3. UserSkill
Connects users with the skills they can teach.

### 4. WantedSkill
Connects users with the skills they want to learn.

### 5. ExchangeRequest
Stores requests between users for direct or credit-based skill exchanges.

### 6. CreditAccount
Stores the current credit balance of each user.

### 7. CreditTransaction
Stores all credit operations, including earned and spent credits.

### 8. Session
Stores scheduled learning sessions between users.

### 9. Conversation
Stores conversations associated with exchange requests.

### 10. Message
Stores messages exchanged between users.

### 11. Review
Stores ratings and feedback submitted by users after completed exchanges.

## 4.3 Entity Summary

| Entity | Main Purpose |
|---|---|
| User | Manage user accounts |
| Skill | Manage available skills |
| UserSkill | Store offered skills |
| WantedSkill | Store wanted skills |
| ExchangeRequest | Manage exchange requests |
| CreditAccount | Manage credit balances |
| CreditTransaction | Track credit operations |
| Session | Manage learning schedules |
| Conversation | Manage chat conversations |
| Message | Store chat messages |
| Review | Store ratings and reviews |

## 4.4 Entity Classification

**Strong Entities:**
- User
- Skill
- ExchangeRequest
- CreditAccount
- CreditTransaction
- Session
- Conversation
- Message
- Review

**Associative Entities:**
- UserSkill
- WantedSkill

These associative entities resolve many-to-many relationships between users and skills.