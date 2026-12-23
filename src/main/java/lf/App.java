package lf;

import jakarta.servlet.*;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.*;
import java.util.*;

/** Front controller: checks sign-in and CSRF token, then calls the service layer. */
@WebServlet("/app/*")
public class App extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
        String page = req.getPathInfo() == null ? "/browse" : req.getPathInfo();
        HttpSession s = req.getSession();
        if (s.getAttribute("csrf") == null) s.setAttribute("csrf", Secrets.random());
        Integer user = (Integer) s.getAttribute("uid");
        if (user == null) page = "/login";
        if (!List.of("/login", "/browse", "/report", "/matches", "/claims", "/history").contains(page)) {
            res.sendError(404);
            return;
        }
        try (Connection c = Db.open()) {
            boolean admin = "admin".equals(s.getAttribute("role"));
            switch (page) {
                case "/browse" -> req.setAttribute("rows",
                    Db.query(c, "SELECT * FROM item_report WHERE status IN ('Reported','Claim pending') ORDER BY report_id DESC"));
                case "/matches" -> req.setAttribute("rows", matches(c, user, admin));
                case "/claims" -> req.setAttribute("rows", claims(c, user, admin));
                case "/history" -> {
                    String like = "%" + text(req, "q") + "%";
                    req.setAttribute("rows", Db.query(c,
                        "SELECT * FROM item_report WHERE status IN ('Returned','Unclaimed') AND item_name LIKE ? ORDER BY report_id DESC", like));
                    req.setAttribute("log", Db.query(c,
                        "SELECT h.*, u.name FROM item_history h JOIN users u ON u.user_id=h.action_by "
                        + "JOIN item_report r ON r.report_id=h.report_id WHERE ? OR r.user_id=? ORDER BY history_id DESC LIMIT 100",
                        admin, user));
                }
                default -> { }
            }
        } catch (SQLException e) {
            throw new ServletException(e);
        }
        req.setAttribute("page", page.substring(1));
        req.getRequestDispatcher("/WEB-INF/views/page.jsp").forward(req, res);
        s.removeAttribute("flash");
    }

    private List<Map<String, Object>> matches(Connection c, int user, boolean admin) throws SQLException {
        List<Map<String, Object>> lost = Db.query(c, "SELECT * FROM item_report WHERE report_type='lost' AND status='Reported'");
        List<Map<String, Object>> found = Db.query(c, "SELECT * FROM item_report WHERE report_type='found' AND status='Reported'");
        List<Map<String, Object>> out = new ArrayList<>();
        for (Map<String, Object> l : lost) {
            boolean mine = ((Number) l.get("user_id")).intValue() == user;
            if (!mine && !admin) continue;
            for (Map<String, Object> f : found) {
                int score = Matcher.score(l, f);
                if (score < Matcher.THRESHOLD) continue;
                boolean claimable = mine && ((Number) f.get("user_id")).intValue() != user
                    && Db.query(c, "SELECT 1 FROM claim WHERE report_id=? AND claimant_id=?", f.get("report_id"), user).isEmpty();
                out.add(Map.of("lost", l, "found", f, "score", score, "questions", claimable
                    ? Db.query(c, "SELECT question_id, question FROM ownership_question WHERE report_id=?", f.get("report_id"))
                    : List.of()));
            }
        }
        out.sort((a, b) -> (int) b.get("score") - (int) a.get("score"));
        return out;
    }

    private List<Map<String, Object>> claims(Connection c, int user, boolean admin) throws SQLException {
        List<Map<String, Object>> rows = Db.query(c,
            "SELECT c.*, r.item_name, r.user_id AS finder_id, u.name AS claimant FROM claim c "
            + "JOIN item_report r ON r.report_id=c.report_id JOIN users u ON u.user_id=c.claimant_id "
            + "WHERE ? OR c.claimant_id=? OR r.user_id=? ORDER BY claim_id DESC", admin, user, user);
        for (Map<String, Object> row : rows) {
            boolean reviewer = admin || ((Number) row.get("finder_id")).intValue() == user;
            row.put("answers", reviewer ? Db.query(c,
                "SELECT q.question, v.given_answer, v.result FROM verification v JOIN ownership_question q "
                + "ON q.question_id=v.question_id WHERE v.claim_id=?", row.get("claim_id")) : List.of());
        }
        return rows;
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
        req.setCharacterEncoding("UTF-8");
        HttpSession s = req.getSession();
        String action = text(req, "action");
        if (s.getAttribute("csrf") == null || !s.getAttribute("csrf").equals(req.getParameter("csrf"))) {
            res.sendError(403, "Your session expired. Go back and reload the page.");
            return;
        }
        String next = "browse";
        try (Connection c = Db.open()) {
            c.setAutoCommit(false);
            try {
                if (action.equals("login")) {
                    List<Map<String, Object>> u = Db.query(c, "SELECT * FROM users WHERE email=?", text(req, "email").toLowerCase(Locale.ROOT));
                    if (u.isEmpty() || !Secrets.matches(raw(req, "password"), (String) u.get(0).get("password_hash")))
                        throw new Service.Problem("Wrong email or password.");
                    signIn(req, u.get(0));
                } else if (action.equals("register")) {
                    String name = text(req, "name"), email = text(req, "email").toLowerCase(), pass = raw(req, "password");
                    if (name.isEmpty() || name.length() > 80 || !email.matches("[^@\\s]+@[^@\\s]+\\.[^@\\s]+")
                            || email.length() > 120 || pass.length() < 8)
                        throw new Service.Problem("Enter your name, a valid email and a password of 8 or more characters.");
                    if (!Db.query(c, "SELECT 1 FROM users WHERE email=?", email).isEmpty())
                        throw new Service.Problem("That email is already registered.");
                    int id = Db.insert(c, "INSERT INTO users(name,email,password_hash,role) VALUES(?,?,?,'student')",
                        name, email, Secrets.hash(pass));
                    signIn(req, Map.of("user_id", id, "name", name, "role", "student"));
                } else if (action.equals("logout")) {
                    s.invalidate();
                    res.sendRedirect(req.getContextPath() + "/app/login");
                    return;
                } else {
                    Integer user = (Integer) s.getAttribute("uid");
                    if (user == null) { res.sendError(401); return; }
                    boolean admin = "admin".equals(s.getAttribute("role"));
                    switch (action) {
                        case "report" -> {
                            next = "report";
                            List<String[]> qs = new ArrayList<>();
                            for (int i = 1; i <= 2; i++) {
                                String question = text(req, "q" + i), answer = text(req, "a" + i);
                                if (question.isEmpty() != answer.isEmpty())
                                    throw new Service.Problem("Complete both the question and answer, or leave both blank.");
                                if (!question.isEmpty()) qs.add(new String[]{question, answer});
                            }
                            int id = Service.report(c, user, text(req, "type"), text(req, "name"), text(req, "category"),
                                text(req, "location"), text(req, "date"), text(req, "description"), qs);
                            s.setAttribute("flash", "Report #" + id + " submitted.");
                            next = "browse";
                        }
                        case "claim" -> {
                            next = "matches";
                            Map<Integer, String> answers = new HashMap<>();
                            for (String k : req.getParameterMap().keySet())
                                if (k.matches("answer_\\d{1,9}")) answers.put(Integer.parseInt(k.substring(7)), text(req, k));
                            s.setAttribute("flash", Service.claim(c, user, number(req, "lost"), number(req, "found"), answers));
                            next = "claims";
                        }
                        case "decide" -> {
                            next = "claims";
                            Service.decide(c, user, admin, number(req, "claim"), text(req, "decision"), text(req, "remarks"));
                            s.setAttribute("flash", "Claim updated.");
                        }
                        case "close" -> {
                            Service.close(c, user, admin, number(req, "report"));
                            s.setAttribute("flash", "Moved to history.");
                        }
                        default -> throw new Service.Problem("Unknown action.");
                    }
                }
                c.commit();
            } catch (Service.Problem p) {
                c.rollback();
                req.getSession().setAttribute("flash", p.getMessage());
                if (action.equals("login") || action.equals("register")) next = "login";
            } catch (SQLException e) {
                c.rollback();
                throw e;
            }
        } catch (SQLException e) {
            throw new ServletException(e);
        }
        res.sendRedirect(req.getContextPath() + "/app/" + next);
    }

    private static void signIn(HttpServletRequest req, Map<String, Object> u) {
        req.changeSessionId();
        HttpSession s = req.getSession();
        s.setAttribute("uid", ((Number) u.get("user_id")).intValue());
        s.setAttribute("name", u.get("name"));
        s.setAttribute("role", u.get("role"));
        s.setAttribute("csrf", Secrets.random());
    }

    private static String raw(HttpServletRequest req, String key) {
        String v = req.getParameter(key);
        return v == null ? "" : v;
    }

    private static String text(HttpServletRequest req, String key) {
        return raw(req, key).trim();
    }

    private static int number(HttpServletRequest req, String key) {
        try { return Integer.parseInt(text(req, key)); }
        catch (NumberFormatException e) { throw new Service.Problem("Invalid request."); }
    }
}
