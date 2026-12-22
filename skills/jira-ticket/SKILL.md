---
name: jira-ticket
description: "Rules for writing Jira tickets. Use before creating a Jira ticket or rewriting its description, whether through the Atlassian MCP, the atlassian skill or a script."
---

# Jira Ticket

- Assign every ticket you create for the user to the user (look up their account id from the current Atlassian user).
- The description has exactly two sections: **Background** (the problem and its impact, in a short paragraph) and **Acceptance Criteria** (observable, testable behaviour bullets).
- No implementation details (file/function names, API parameters, design choices); those belong in the OpenSpec change or PR.
- Bugs: Background also gives the root cause (e.g. missing API parameter, wrong request behaviour), and Acceptance Criteria are technical and testable, still without file/function names.
