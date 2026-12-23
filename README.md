# Smart Lost and Found System for Campus (JSP, Servlets, JDBC, MySQL)

## Requirements
JDK 17 or newer, Apache Tomcat 10.1 (not 9), MySQL 8 or MariaDB, and Maven.

## Run
1. Load the database (this erases existing lostfound tables):
   `mysql -u root -p < db/schema.sql`
2. Create the application user in MySQL:
   `CREATE USER 'lostfound'@'localhost' IDENTIFIED BY 'lostfound';`
   `GRANT SELECT, INSERT, UPDATE ON lostfound.* TO 'lostfound'@'localhost';`
3. Build: `mvn clean package`
4. Copy `target/lostfound.war` into Tomcat's `webapps` folder and start Tomcat.
5. Open http://localhost:8080/lostfound/

To use other database settings, set LF_DB_URL, LF_DB_USER and LF_DB_PASSWORD.

## Demo accounts (password: Demo@1234)
aisha@campus.test, rahul@campus.test, priya@campus.test, admin@campus.test

## Included sample data
The schema seeds 12 simulated campus reports across lost and found categories, including wallet, bottle, calculator and bag examples. The matching screen compares category, item-name tokens, description tokens and campus proximity. A potential match is shown at a score of 45 or higher.

## Five-minute demo
1. Aisha: Matches, claim the wallet with the answers `dog` and `sbi`.
2. Rahul: Claims, confirm handover.
3. Priya: Matches, claim the calculator with a wrong answer, then dispute it in Claims.
4. Admin: Claims, give a reason and approve or reject.
5. History: show returned items and the activity log.

## Layers
Browser -> JSP (page.jsp) -> Servlet (App) -> Service and Matcher -> JDBC (Db) -> Database

The ownership_question table stores salted PBKDF2 answer hashes separately from claims. Failed checks can be retried; a claimant is blocked only when they already have a disputed, approved or returned claim for the same found report. The matching score is explainable: category 25, item name 30, description 25 and location 20.
For demonstration use only: there is no HTTPS setup, sign-in attempt limit or connection pool.
