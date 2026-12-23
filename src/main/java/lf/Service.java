package lf;

import java.sql.*;
import java.time.LocalDate;
import java.util.*;

/** Business rules. Each action runs inside one database transaction. */
public final class Service {
    public static final List<String> CATEGORIES = List.of("Electronics", "Bags", "Stationery", "Accessories", "Documents", "Other");
    public static final List<String> PLACES = List.of("Library", "Reading Room", "Canteen", "Food Court", "Computer Lab",
        "Lecture Hall", "Sports Ground", "Gym", "Main Gate", "Parking");

    /** A message that is safe to show to the user. */
    public static class Problem extends RuntimeException {
        public Problem(String message) { super(message); }
    }

    private static void require(boolean ok, String message) {
        if (!ok) throw new Problem(message);
    }

    private static Map<String, Object> one(Connection c, String sql, Object... args) throws SQLException {
        List<Map<String, Object>> rows = Db.query(c, sql, args);
        require(!rows.isEmpty(), "That record does not exist.");
        return rows.get(0);
    }

    private static void history(Connection c, Object report, String status, int user) throws SQLException {
        Db.update(c, "INSERT INTO item_history(report_id,status,action_by) VALUES(?,?,?)", report, status, user);
    }

    private static void setStatus(Connection c, Object report, String status, int user) throws SQLException {
        Db.update(c, "UPDATE item_report SET status=? WHERE report_id=?", status, report);
        history(c, report, status, user);
    }

    public static int report(Connection c, int user, String type, String name, String category, String location,
                             String date, String description, List<String[]> questions) throws SQLException {
        require(type.equals("lost") || type.equals("found"), "Choose lost or found.");
        require(!name.isBlank() && name.length() <= 80, "Enter an item name (80 characters at most).");
        require(!description.isBlank() && description.length() <= 500, "Enter a description (500 characters at most).");
        require(CATEGORIES.contains(category) && PLACES.contains(location), "Choose a category and location.");
        LocalDate day;
        try { day = LocalDate.parse(date); } catch (Exception e) { throw new Problem("Enter a valid date."); }
        require(!day.isAfter(LocalDate.now()), "The date cannot be in the future.");
        require(!type.equals("found") || !questions.isEmpty(), "Found items need at least one question and answer.");
        require(questions.size() <= 2, "Add no more than two ownership questions.");

        int id = Db.insert(c, "INSERT INTO item_report(user_id,report_type,item_name,category,location,event_date,description) VALUES(?,?,?,?,?,?,?)",
            user, type, name, category, location, day.toString(), description);
        if (type.equals("found"))
            for (String[] q : questions) {
                require(q[0] != null && !q[0].isBlank() && q[0].length() <= 200,
                    "Each ownership question must contain 1–200 characters.");
                require(q[1] != null && !q[1].isBlank() && q[1].length() <= 200,
                    "Each ownership answer must contain 1–200 characters.");
                Db.update(c, "INSERT INTO ownership_question(report_id,question,answer_hash) VALUES(?,?,?)",
                    id, q[0].trim(), Secrets.hash(Secrets.normalise(q[1])));
            }
        history(c, id, "Reported", user);
        return id;
    }

    public static String claim(Connection c, int user, int lostId, int foundId, Map<Integer, String> answers) throws SQLException {
        // Lock the found item so two claims cannot both be approved.
        Map<String, Object> found = one(c, "SELECT * FROM item_report WHERE report_id=? AND report_type='found' FOR UPDATE", foundId);
        Map<String, Object> lost = one(c, "SELECT * FROM item_report WHERE report_id=? AND report_type='lost' FOR UPDATE", lostId);
        require(((Number) lost.get("user_id")).intValue() == user, "You can only claim for your own lost report.");
        require(((Number) found.get("user_id")).intValue() != user, "You cannot claim an item you reported.");
        require(found.get("status").equals("Reported") && lost.get("status").equals("Reported"), "This item is not open for claims.");
        require(Matcher.score(lost, found) >= Matcher.THRESHOLD, "These reports do not match.");
        require(Db.query(c, "SELECT 1 FROM claim WHERE report_id=? AND claimant_id=? AND status IN ('Disputed','Approved','Returned')",
            foundId, user).isEmpty(), "You already have an active or completed claim for this item.");

        List<Map<String, Object>> questions = Db.query(c, "SELECT * FROM ownership_question WHERE report_id=?", foundId);
        require(!questions.isEmpty(), "This item has no verification questions.");
        int claim = Db.insert(c, "INSERT INTO claim(report_id,lost_report_id,claimant_id,status) VALUES(?,?,?,'Failed check')",
            foundId, lostId, user);
        boolean all = true;
        for (Map<String, Object> q : questions) {
            int qid = ((Number) q.get("question_id")).intValue();
            String given = answers.getOrDefault(qid, "").trim();
            require(!given.isEmpty() && given.length() <= 200, "Answer every question.");
            boolean ok = Secrets.matches(Secrets.normalise(given), (String) q.get("answer_hash"));
            all &= ok;
            Db.update(c, "INSERT INTO verification(claim_id,question_id,given_answer,result) VALUES(?,?,?,?)", claim, qid, given, ok);
        }
        if (all) {
            Db.update(c, "UPDATE claim SET status='Approved' WHERE claim_id=?", claim);
            setStatus(c, foundId, "Claim pending", user);
            setStatus(c, lostId, "Claim pending", user);
        } else {
            history(c, foundId, "Claim failed check", user);
        }
        return all ? "Verified. Waiting for handover." : "The answers did not match. You can dispute this on the Claims page.";
    }

    /** action: dispute, approve, reject or handover. */
    public static void decide(Connection c, int user, boolean admin, int claimId, String action, String remarks) throws SQLException {
        Map<String, Object> ref = one(c, "SELECT report_id FROM claim WHERE claim_id=?", claimId);
        Map<String, Object> found = one(c, "SELECT * FROM item_report WHERE report_id=? FOR UPDATE", ref.get("report_id"));
        Map<String, Object> claim = one(c, "SELECT * FROM claim WHERE claim_id=? FOR UPDATE", claimId);
        Object foundId = found.get("report_id"), lostId = claim.get("lost_report_id");
        String status = (String) claim.get("status");
        boolean claimant = ((Number) claim.get("claimant_id")).intValue() == user;
        boolean finder = ((Number) found.get("user_id")).intValue() == user;

        switch (action) {
            case "dispute" -> {
                require(claimant && status.equals("Failed check"), "You cannot dispute this claim.");
                require(found.get("status").equals("Reported"), "Another claim on this item is being processed.");
                Map<String, Object> lost = one(c, "SELECT status FROM item_report WHERE report_id=? FOR UPDATE", lostId);
                require(lost.get("status").equals("Reported"), "Your lost report is already in another claim.");
                status = "Disputed";
                setStatus(c, foundId, "Claim pending", user);
                setStatus(c, lostId, "Claim pending", user);
            }
            case "approve", "reject" -> {
                require(admin && status.equals("Disputed"), "Only an admin can decide a disputed claim.");
                require(!remarks.isBlank() && remarks.length() <= 300, "Enter the reason for your decision.");
                status = action.equals("approve") ? "Approved" : "Rejected";
                if (action.equals("reject")) {
                    setStatus(c, foundId, "Reported", user);
                    setStatus(c, lostId, "Reported", user);
                } else {
                    history(c, foundId, "Claim approved by admin", user);
                }
                Db.update(c, "INSERT INTO admin_action(admin_id,claim_id,decision,remarks) VALUES(?,?,?,?)", user, claimId, status, remarks);
            }
            case "handover" -> {
                require((finder || admin) && status.equals("Approved"), "Only the finder or an admin can confirm handover.");
                status = "Returned";
                setStatus(c, foundId, "Returned", user);
                setStatus(c, lostId, "Returned", user);
            }
            default -> throw new Problem("Unknown action.");
        }
        Db.update(c, "UPDATE claim SET status=? WHERE claim_id=?", status, claimId);
    }

    public static void close(Connection c, int user, boolean admin, int reportId) throws SQLException {
        Map<String, Object> r = one(c, "SELECT * FROM item_report WHERE report_id=? FOR UPDATE", reportId);
        require(admin || ((Number) r.get("user_id")).intValue() == user, "You cannot close this report.");
        require(r.get("status").equals("Reported"), "Only an open report without a pending claim can be closed.");
        setStatus(c, reportId, "Unclaimed", user);
    }
}
