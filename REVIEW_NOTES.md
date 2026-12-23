# Code review and changes

## Improvements made
- Replaced the basic interface with a responsive CampusCare UI for sign-in, registration, reporting, browsing, matches, claims and history.
- Added a clearer lost/found report selector and only enables private ownership questions for found-item reports.
- Improved form feedback, status labels, responsive layouts and empty states.
- Reworked matching into an explainable 100-point score: category (25), item-name token similarity (30), description token similarity (25), and location (20). Exact locations score 20; configured nearby campus locations score 12. A category mismatch or found date earlier than the lost date returns 0. Threshold: 45.
- Fixed partial ownership question/answer submissions so they return a validation error instead of silently dropping incomplete pairs.
- Allowed a claimant to retry after a failed verification or rejected dispute. Disputed, approved and returned claims still block another claim for the same found report.
- Updated both the SQL schema and schema generator to remove the old one-claim-ever uniqueness constraint.
- Login email lookup is now case-insensitive.

## Validation performed
- Compiled Matcher, Secrets, Db and Service successfully with JDK 21.
- Ran sample matcher checks for the seeded wallet and calculator examples; both exceed the configured threshold. A category mismatch returns 0.
- Verified the revised ZIP archive integrity.

## Validation not performed in this environment
- Maven is not installed, so a complete WAR build was not possible.
- A MySQL/MariaDB server is not available, so database-backed login, report, claim, dispute, handover and history flows were not integration-tested.
- The installed servlet API is the older `javax.servlet` API, while this project correctly targets Jakarta Servlet 6.0 / Tomcat 10.1. Compile the complete project with Maven in an environment with the declared dependencies.

## Important database note
The schema script drops and recreates the project tables. Back up any existing data before running it. To apply the retry-claim change to an existing database, migrate the old unique index on `(report_id, claimant_id)` to a normal non-unique index, or recreate the demo database from `db/schema.sql`.
