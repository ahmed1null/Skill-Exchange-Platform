# 6. Relationship Identification

## 6.1 Introduction
Relationship Identification defines how entities are connected to each other and determines the cardinality of each relationship.

## 6.2 Main Relationships

### 1. User and UserSkill
- One user can offer many skills.
- Each UserSkill record belongs to one user.
- Cardinality: One-to-Many (1:M).

### 2. Skill and UserSkill
- One skill can be offered by many users.
- Each UserSkill record refers to one skill.
- Cardinality: One-to-Many (1:M).

### 3. User and WantedSkill
- One user can want to learn many skills.
- Each WantedSkill record belongs to one user.
- Cardinality: One-to-Many (1:M).

### 4. Skill and WantedSkill
- One skill can be wanted by many users.
- Each WantedSkill record refers to one skill.
- Cardinality: One-to-Many (1:M).

### 5. User and ExchangeRequest
- A user can create multiple exchange requests.
- Each request has one requester.
- Cardinality: One-to-Many (1:M).

### 6. User and ExchangeRequest (Recipient)
- A user can receive multiple exchange requests.
- Each request has one recipient.
- Cardinality: One-to-Many (1:M).

### 7. User and CreditAccount
- Each user has one credit account.
- Each credit account belongs to one user.
- Cardinality: One-to-One (1:1).

### 8. CreditAccount and CreditTransaction
- One credit account can have many transactions.
- Each transaction belongs to one credit account.
- Cardinality: One-to-Many (1:M).

### 9. ExchangeRequest and Session
- One exchange request can contain multiple sessions.
- Each session belongs to one exchange request.
- Cardinality: One-to-Many (1:M).

### 10. ExchangeRequest and Conversation
- One exchange request can have zero or one conversation.
- Each conversation belongs to one exchange request.
- Cardinality: One-to-Zero-or-One (1:0..1).

### 11. Conversation and Message
- One conversation can contain many messages.
- Each message belongs to one conversation.
- Cardinality: One-to-Many (1:M).

### 12. User and Message
- One user can send many messages.
- Each message has one sender.
- Cardinality: One-to-Many (1:M).

### 13. ExchangeRequest and Review
- One completed exchange request can have multiple reviews.
- Each review belongs to one exchange request.
- Cardinality: One-to-Many (1:M).

### 14. User and Review (Reviewer)
- One user can submit multiple reviews.
- Each review has one reviewer.
- Cardinality: One-to-Many (1:M).

### 15. User and Review (Reviewed User)
- One user can receive multiple reviews.
- Each review identifies one reviewed user.
- Cardinality: One-to-Many (1:M).

## 6.3 Many-to-Many Relationships

The relationship between User and Skill is many-to-many.

This relationship is resolved using two associative entities:

- UserSkill: connects users with skills they can teach.
- WantedSkill: connects users with skills they want to learn.

## 6.4 Relationship Constraints
- A user cannot send an exchange request to themselves.
- A conversation must belong to a valid exchange request.
- A message must belong to a valid conversation.
- A review must belong to a completed exchange request.
- A review must be submitted by a user different from the reviewed user.
- A session must belong to an accepted exchange request.

## 6.5 Conclusion
These relationships define the logical structure of the database and will be used to construct the Entity Relationship Diagram (ERD).