# 7. Database Normalization

## 7.1 Introduction
Database Normalization is the process of organizing database tables to reduce data redundancy and improve data integrity.

The Skill Exchange Platform database will be designed using normalization principles.

## 7.2 First Normal Form (1NF)

A table is in First Normal Form when:
- Each column contains atomic values.
- Each record is unique.
- There are no repeating groups or multiple values in a single column.

**Application in the Project:**

- User information is stored in the User table.
- Offered skills are stored separately in UserSkill.
- Wanted skills are stored separately in WantedSkill.
- Multiple messages are stored as separate records in the Message table.

This prevents storing multiple skills or messages inside a single field.

## 7.3 Second Normal Form (2NF)

A table is in Second Normal Form when:
- It is already in First Normal Form.
- Every non-key attribute depends on the entire primary key.
- There are no partial dependencies.

**Application in the Project:**

The UserSkill and WantedSkill tables use composite primary keys consisting of user_id and skill_id.

Attributes such as proficiency_level and desired_level depend on the complete combination of user and skill.

## 7.4 Third Normal Form (3NF)

A table is in Third Normal Form when:
- It is already in Second Normal Form.
- Non-key attributes depend only on the primary key.
- There are no transitive dependencies.

**Application in the Project:**

- User information is stored in the User table.
- Skill information is stored in the Skill table.
- Credit transactions are stored separately from user profile information.
- Messages are stored separately from conversation information.

This reduces unnecessary duplication and improves data consistency.

## 7.5 Benefits of Normalization
- Reduces data redundancy.
- Improves data consistency.
- Prevents update anomalies.
- Prevents insertion anomalies.
- Prevents deletion anomalies.
- Makes database maintenance easier.

## 7.6 Conclusion
The database will be reviewed against 1NF, 2NF, and 3NF before implementation to ensure an organized and reliable relational structure.