# Skill Exchange Platform

<p align="center">
  <strong>Learn New Skills. Share Your Knowledge. Exchange Experiences.</strong>
</p>

## About The Project

Skill Exchange Platform is a database-driven platform that connects people who want to share their knowledge and learn new skills from others.

The platform allows users to offer skills they can teach, discover skills they want to learn, and connect with suitable learning partners.

The system supports two exchange models: Direct Skill Exchange and Credit-Based Exchange.

## Project Objectives

- Connect users who want to teach and learn skills.
- Manage user profiles and skill information.
- Provide an effective skill search and matching system.
- Support direct and credit-based skill exchanges.
- Organize learning sessions and schedules.
- Enable communication between users through chat.
- Allow users to rate and review their learning partners.
- Maintain data integrity and consistency.

## Main Features

| Feature | Description |
|---|---|
| User Management | Registration and profile management |
| Skill Management | Manage offered and wanted skills |
| Search & Matching | Discover suitable learning partners |
| Direct Exchange | Exchange skills directly between users |
| Credit System | Earn and spend credits |
| Scheduling | Arrange learning sessions |
| Chat System | Communicate with other users |
| Rating & Reviews | Evaluate learning experiences |

## Exchange Models

### 1. Direct Skill Exchange

Users exchange skills directly. Each participant teaches a skill to the other in return for learning another skill.

### 2. Credit-Based Exchange

Users earn credits by teaching others and spend credits to learn skills from other users.

## Technologies Used

- **Database:** PostgreSQL
- **Database Management:** pgAdmin 4
- **Code Editor:** Visual Studio Code
- **Database Diagrams:** Draw.io (diagrams.net)
- **Query Language:** SQL

## Project Structure

```text
Skill-Exchange-Platform/
│
├── database/
│   ├── schema.sql
│   ├── insert-data.sql
│   ├── queries.sql
│   └── views.sql
│
├── diagrams/
│   ├── ERD.drawio
│   ├── ERD.png
│   ├── Relational-Schema.drawio
│   └── Relational-Schema.png
│
├── docs/
│   ├── 01-project-overview.md
│   ├── 02-business-rules.md
│   ├── 03-functional-requirements.md
│   ├── 04-entity-identification.md
│   ├── 05-attribute-identification.md
│   ├── 06-relationship-identification.md
│   ├── 07-normalization.md
│   └── 08-implementation-and-testing.md
│
├── screenshots/
│
└── README.md
```

## Database Design

The database is designed around the following main entities:

- User
- Skill
- UserSkill
- WantedSkill
- ExchangeRequest
- CreditAccount
- CreditTransaction
- Session
- Conversation
- Message
- Review

The final Entity Relationship Diagram (ERD) and relational schema will be added after the database design is approved.

## Project Documentation

Detailed project documentation is available in the `docs/` directory.

It includes:

1. Project Overview
2. Business Rules
3. Functional Requirements
4. Entity Identification
5. Attribute Identification
6. Relationship Identification
7. Database Normalization
8. Implementation and Testing

## Project Status

**Current Status:** Database Analysis and Design.

The project is currently in the documentation and database design phase. SQL implementation and testing will follow after the ERD and relational schema are finalized.

## Future Improvements

- Advanced skill matching.
- Improved user recommendations.
- Notifications for exchange requests and sessions.
- Enhanced credit transaction management.
- Additional database reports and analytics.

---

**Skill Exchange Platform**

*Learn Together. Grow Together.*