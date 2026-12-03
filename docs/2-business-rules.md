# 2. Business Rules

## 2.1 User Management
1. Each user must have a unique user ID.
2. Each user must register using a unique email address.
3. A user can offer multiple skills.
4. A user can want to learn multiple skills.
5. A user can update their profile information.

## 2.2 Skill Management
6. Each skill must have a unique skill ID.
7. Each skill must have a name and category.
8. A skill can be offered by many users.
9. A skill can be requested by many users.
10. A user cannot add the same skill more than once to their offered skills list.

## 2.3 Direct Exchange
11. A user can send a direct exchange request to another user.
12. A direct exchange request must specify the skill the requester wants to learn.
13. A direct exchange request must specify the skill the requester offers in return.
14. The recipient must be able to offer the requested skill.
15. Both participants must agree before the direct exchange becomes accepted.
16. An accepted direct exchange can contain multiple learning sessions.
17. Direct exchanges do not require credits.

## 2.4 Credit-Based Exchange
18. A user can request to learn a skill using credits.
19. The requested skill must be offered by the recipient.
20. The credit amount must be specified according to platform rules.
21. Users earn credits by providing teaching sessions.
22. Users spend credits when receiving teaching sessions.
23. The system must prevent users from spending more credits than their available balance.
24. Every credit operation must be recorded in a transaction history.
25. Credit transactions must be associated with the relevant user and activity.

## 2.5 Exchange Request Management
26. Every exchange request must have a unique request ID.
27. Every request must have a requester and a recipient.
28. Every request must specify its exchange type: DIRECT or CREDIT.
29. Every request must have a status.
30. A request can be pending, accepted, rejected, cancelled, or completed.
31. Users must not send exchange requests to themselves.

## 2.6 Sessions and Scheduling
32. An accepted exchange can have one or more learning sessions.
33. Each session must have a start date and end date.
34. The end time must be later than the start time.
35. Each session must have a status.
36. Sessions can be scheduled, completed, cancelled, or rescheduled.
37. Only authorized exchange participants can manage their sessions.

## 2.7 Chat System
38. Users can communicate through conversations associated with exchange requests.
39. Each message must have a sender and a timestamp.
40. Each message must belong to a conversation.
41. Only authorized participants can access the conversation.
42. A conversation can contain multiple messages.

## 2.8 Ratings and Reviews
43. Users can review other users after an eligible completed exchange.
44. Each review must have a rating.
45. The rating must be between 1 and 5.
46. A review may contain a written comment.
47. A user cannot review themselves.
48. A reviewer can submit only one review per completed exchange.

## 2.9 Search and Matching
49. Users can search for skills by name.
50. Users can discover people who offer the skills they want to learn.
51. The matching process should compare offered skills with wanted skills.

## 2.10 Credit System Policy
The exact credit earning rate, spending rate, and transaction rules must be determined before database implementation.

The platform will maintain a transaction history to ensure accurate credit tracking.