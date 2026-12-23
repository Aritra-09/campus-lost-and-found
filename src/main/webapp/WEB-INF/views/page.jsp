<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" import="java.util.*,lf.Service" %>
<%!
  static String e(Object o) {
    return o == null ? "" : o.toString().replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;").replace("'","&#39;");
  }
  static String options(List<String> values) {
    StringBuilder b = new StringBuilder();
    for (String v : values) b.append("<option value=\"").append(e(v)).append("\">").append(e(v)).append("</option>");
    return b.toString();
  }
%>
<%
  String view = (String) request.getAttribute("page");
  String ctx = request.getContextPath();
  Integer uid = (Integer) session.getAttribute("uid");
  boolean admin = "admin".equals(session.getAttribute("role"));
  String start = "<form method='post' action='" + ctx + "/app/post'><input type='hidden' name='csrf' value='" + e(session.getAttribute("csrf")) + "'>";
  List<Map<String,Object>> rows = (List<Map<String,Object>>) request.getAttribute("rows");
%>
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>CampusCare — Lost &amp; Found</title><link rel="stylesheet" href="<%= ctx %>/style.css"></head>
<body>
<header class="topbar"><a class="brand" href="<%= ctx %>/app/browse"><span class="brand-mark">C</span><span>Campus<span class="brand-light">Care</span><small>LOST &amp; FOUND PORTAL</small></span></a>
<% if (uid != null) { %><nav class="main-nav">
<% for (String p : new String[]{"browse","report","matches","claims","history"}) { String label = p.equals("browse") ? "Explore items" : p.equals("report") ? "Create report" : Character.toUpperCase(p.charAt(0)) + p.substring(1); %>
<a class="<%= view.equals(p) ? "active" : "" %>" href="<%= ctx %>/app/<%= p %>"><%= label %></a><% } %>
</nav><div class="user-area"><span class="avatar"><%= e(session.getAttribute("name")).substring(0,1).toUpperCase() %></span><span class="user-name"><%= e(session.getAttribute("name")) %><small><%= admin ? "Administrator" : "Student account" %></small></span>
<%= start %><input type="hidden" name="action" value="logout"><button class="button button-quiet button-small">Sign out</button></form></div><% } %>
</header>
<main class="shell">
<% if (session.getAttribute("flash") != null) { %><div class="flash" role="status"><span class="flash-icon">✓</span><%= e(session.getAttribute("flash")) %></div><% } %>
<% if (view.equals("login")) { %>
<section class="auth-layout"><div class="auth-intro"><span class="eyebrow">YOUR CAMPUS. YOUR COMMUNITY.</span><h1>Lost something?<br><em>Let's bring it home.</em></h1><p>A smarter, safer way to reconnect lost belongings with the people they belong to.</p><div class="auth-points"><span>✓ Verified ownership</span><span>✓ Campus-wide reports</span><span>✓ Secure claim process</span></div></div>
<div class="auth-panels"><section class="panel"><div class="panel-heading"><span class="eyebrow">WELCOME BACK</span><h2>Sign in</h2><p>Access your campus lost &amp; found account.</p></div><%= start %><input type="hidden" name="action" value="login"><label>Email address<input type="email" name="email" placeholder="you@college.edu" autocomplete="username" required></label><label>Password<input type="password" name="password" placeholder="Enter your password" autocomplete="current-password" required></label><button class="button button-primary button-full">Sign in <span>→</span></button></form></section>
<section class="panel panel-muted"><div class="panel-heading"><span class="eyebrow">NEW HERE?</span><h2>Create an account</h2><p>Join your campus community in a few seconds.</p></div><%= start %><input type="hidden" name="action" value="register"><label>Full name<input name="name" placeholder="Your name" autocomplete="name" required maxlength="80"></label><label>Email address<input type="email" name="email" placeholder="you@college.edu" autocomplete="email" required></label><label>Create password<input type="password" name="password" placeholder="At least 8 characters" autocomplete="new-password" required minlength="8"></label><button class="button button-dark button-full">Create account <span>→</span></button></form></section></div></section>
<% } else if (view.equals("report")) { %>
<div class="page-heading"><span class="eyebrow">CONTRIBUTE TO YOUR CAMPUS</span><h1>Create an item report</h1><p>Share the details so the right person can find their way back to their belongings.</p></div>
<section class="panel form-panel"><%= start %><input type="hidden" name="action" value="report">
<div class="form-section"><div class="section-number">01</div><div class="section-content"><h2>What happened?</h2><p>Start by telling us whether you lost or found an item.</p><div class="type-choice"><label class="choice"><input type="radio" name="type" value="lost" checked><span><b>↗ I lost something</b><small>I'm looking for an item</small></span></label><label class="choice"><input type="radio" name="type" value="found"><span><b>＋ I found something</b><small>I've found an item on campus</small></span></label></div></div></div>
<div class="form-section"><div class="section-number">02</div><div class="section-content"><h2>Item details</h2><p>Be as specific as possible to improve matching.</p><div class="field-grid"><label class="span-2">Item name<input name="name" placeholder="e.g. Black leather wallet" required maxlength="80"></label><label>Category<select name="category"><%= options(Service.CATEGORIES) %></select></label><label>Campus location<select name="location"><%= options(Service.PLACES) %></select></label><label>Date lost / found<input type="date" name="date" required max="<%= java.time.LocalDate.now() %>"></label><label class="span-2">Description<textarea name="description" rows="4" placeholder="Describe colour, brand, identifying marks or other useful details..." required maxlength="500"></textarea><small class="hint">Avoid sharing private identifying details publicly.</small></label></div></div></div>
<div class="form-section verification-section" id="verification-section"><div class="section-number">03</div><div class="section-content"><h2>Ownership verification</h2><p>Only people who found an item should add details that only its owner would know. These questions stay hidden from public reports.</p><div class="field-grid"><label class="span-2">Private question 1<input name="q1" maxlength="200" placeholder="e.g. What is the keychain attached to it?"></label><label class="span-2">Correct answer 1<input name="a1" maxlength="200" placeholder="Only the real owner should know"></label><label class="span-2">Private question 2 <span class="optional">(optional)</span><input name="q2" maxlength="200" placeholder="Another detail only the owner knows"></label><label class="span-2">Correct answer 2<input name="a2" maxlength="200" placeholder="Keep this answer private"></label></div></div></div>
<div class="form-actions"><a class="text-link" href="<%= ctx %>/app/browse">Cancel</a><button class="button button-primary">Submit report <span>→</span></button></div></form></section>
<% } else if (view.equals("browse") || view.equals("history")) { %>
<div class="page-heading heading-row"><div><span class="eyebrow"><%= view.equals("history") ? "CAMPUS RECORDS" : "CAMPUS COMMUNITY" %></span><h1><%= view.equals("history") ? "Item history" : "Explore lost & found" %></h1><p><%= view.equals("history") ? "A record of returned and unclaimed belongings." : "Browse recent reports and help reunite belongings with their owners." %></p></div><% if (view.equals("browse")) { %><a class="button button-primary" href="<%= ctx %>/app/report">＋ Create a report</a><% } %></div>
<% if (view.equals("history")) { %><form class="search-bar" method="get"><span>⌕</span><input name="q" value="<%= e(request.getParameter("q")) %>" placeholder="Search item name"><button class="button button-dark button-small">Search</button></form><% } %>
<div class="results-meta"><span><b><%= rows.size() %></b> <%= view.equals("history") ? "history records" : "recent reports" %></span><span class="live-dot">Campus reports</span></div>
<div class="card-grid">
<% if (rows.isEmpty()) { %><div class="empty-state"><div class="empty-icon">⌕</div><h2>Nothing to show just yet</h2><p><%= view.equals("history") ? "Returned and unclaimed items will appear here." : "Be the first to add a report, or check back soon." %></p><% if (view.equals("browse")) { %><a class="button button-primary" href="<%= ctx %>/app/report">Create a report</a><% } %></div><% }
for (Map<String,Object> r : rows) { boolean own = ((Number) r.get("user_id")).intValue() == uid; boolean hide = r.get("report_type").equals("found") && !own && !admin; String kind = r.get("report_type").toString(); %>
<article class="item-card"><div class="item-card-top"><span class="item-type <%= kind %>"><%= kind.equals("lost") ? "↗ LOST ITEM" : "＋ FOUND ITEM" %></span><span class="item-id">#<%= r.get("report_id") %></span></div><h3><%= e(r.get("item_name")) %></h3><div class="item-meta"><span>⌖ <%= e(r.get("location")) %></span><span>◷ <%= e(r.get("event_date")) %></span></div><p class="item-description"><%= hide ? "The detailed description is kept private to protect ownership verification." : e(r.get("description")) %></p><div class="item-card-bottom"><span class="status-pill"><%= e(r.get("status")) %></span><span class="category-label"><%= e(r.get("category")) %></span></div>
<% if ((own || admin) && r.get("status").equals("Reported")) { %><%= start %><input type="hidden" name="action" value="close"><input type="hidden" name="report" value="<%= r.get("report_id") %>"><button class="button button-outline button-small">Close as unclaimed</button></form><% } %></article><% } %></div>
<% if (view.equals("history")) { %><section class="panel activity-panel"><div class="panel-heading"><span class="eyebrow">AUDIT TRAIL</span><h2>Recent activity</h2><p>Actions recorded across your reports.</p></div><div class="activity-list"><% List<Map<String,Object>> logs = (List<Map<String,Object>>) request.getAttribute("log"); if (logs.isEmpty()) { %><p class="muted">No activity recorded yet.</p><% } for (Map<String,Object> h : logs) { %><div class="activity-row"><span class="activity-dot"></span><div><b><%= e(h.get("status")) %></b><small>Report #<%= h.get("report_id") %> · by <%= e(h.get("name")) %></small></div><time><%= e(h.get("action_date")) %></time></div><% } %></div></section><% } %>
<% } else if (view.equals("matches")) { %>
<div class="page-heading"><span class="eyebrow">SMART MATCHING</span><h1>Possible matches</h1><p>We compare item names, descriptions, categories and campus locations to find likely matches for your lost reports.</p></div>
<div class="results-meta"><span><b><%= rows.size() %></b> potential matches</span><span class="live-dot">Sorted by match score</span></div><div class="stack-list">
<% if (rows.isEmpty()) { %><div class="empty-state"><div class="empty-icon">⌕</div><h2>No matches found yet</h2><p>We'll show potential matches here when a found-item report is similar to one of your open lost reports.</p></div><% }
for (Map<String,Object> m : rows) { Map<String,Object> l = (Map<String,Object>)m.get("lost"), f = (Map<String,Object>)m.get("found"); List<Map<String,Object>> qs = (List<Map<String,Object>>)m.get("questions"); int score = ((Number)m.get("score")).intValue(); %>
<article class="match-card"><div class="match-header"><span class="eyebrow">POTENTIAL MATCH</span><span class="match-score"><b><%= score %>%</b> match</span></div><div class="match-progress"><span style="width:<%= score %>%"></span></div><div class="match-columns"><div><small>YOUR LOST REPORT · #<%= l.get("report_id") %></small><h3><%= e(l.get("item_name")) %></h3><p><%= e(l.get("location")) %> · <%= e(l.get("event_date")) %></p></div><div class="match-arrow">↔</div><div><small>FOUND REPORT · #<%= f.get("report_id") %></small><h3><%= e(f.get("item_name")) %></h3><p><%= e(f.get("location")) %> · <%= e(f.get("event_date")) %></p></div></div>
<% if (!qs.isEmpty()) { %><div class="verify-box"><h4>Verify that this item belongs to you</h4><p>Answer the private questions set by the finder. Your answers are checked securely.</p><%= start %><input type="hidden" name="action" value="claim"><input type="hidden" name="lost" value="<%= l.get("report_id") %>"><input type="hidden" name="found" value="<%= f.get("report_id") %>"><div class="field-grid"><% for (Map<String,Object> q : qs) { %><label class="span-2"><%= e(q.get("question")) %><input name="answer_<%= q.get("question_id") %>" required maxlength="200" autocomplete="off"></label><% } %></div><button class="button button-primary">Submit ownership claim <span>→</span></button></form></div><% } else { %><p class="match-note">This match is not currently available for a new claim.</p><% } %></article><% } %></div>
<% } else if (view.equals("claims")) { %>
<div class="page-heading"><span class="eyebrow">CLAIM CENTRE</span><h1>Claims &amp; verification</h1><p>Track ownership checks, resolve disputed claims and confirm successful handovers.</p></div><div class="stack-list">
<% if (rows.isEmpty()) { %><div class="empty-state"><div class="empty-icon">✓</div><h2>No claims to review</h2><p>Claims you submit or need to review will appear here.</p></div><% }
for (Map<String,Object> c : rows) { String st = (String)c.get("status"); boolean claimant = ((Number)c.get("claimant_id")).intValue() == uid; boolean finder = ((Number)c.get("finder_id")).intValue() == uid; String hidden = "<input type='hidden' name='action' value='decide'><input type='hidden' name='claim' value='" + c.get("claim_id") + "'>"; %>
<article class="claim-card"><div class="claim-heading"><div><span class="eyebrow">CLAIM #<%= c.get("claim_id") %></span><h3><%= e(c.get("item_name")) %></h3></div><span class="status-pill status-<%= st.toLowerCase(Locale.ROOT).replace(' ','-') %>"><%= e(st) %></span></div><p class="claimant-line">Claim submitted by <b><%= e(c.get("claimant")) %></b></p>
<% for (Map<String,Object> a : (List<Map<String,Object>>)c.get("answers")) { boolean ok = a.get("result") instanceof Boolean ? (Boolean)a.get("result") : ((Number)a.get("result")).intValue() == 1; %><div class="answer-row"><span><%= e(a.get("question")) %><small>Answer: <%= e(a.get("given_answer")) %></small></span><b class="<%= ok ? "answer-good" : "answer-bad" %>"><%= ok ? "✓ Correct" : "✕ Incorrect" %></b></div><% } %>
<div class="claim-actions"><% if (claimant && st.equals("Failed check")) { %><%= start %><%= hidden %><button class="button button-outline" name="decision" value="dispute">Dispute this result</button></form><% } %>
<% if (admin && st.equals("Disputed")) { %><%= start %><%= hidden %><label class="remarks-label">Admin review reason<input name="remarks" required maxlength="300" placeholder="Enter the reason for your decision"></label><button class="button button-primary" name="decision" value="approve">Approve claim</button><button class="button button-danger" name="decision" value="reject">Reject claim</button></form><% } %>
<% if ((finder || admin) && st.equals("Approved")) { %><%= start %><%= hidden %><button class="button button-primary" name="decision" value="handover">Confirm item handover <span>→</span></button></form><% } %></div></article><% } %></div>
<% } %>
<footer class="footer"><span>CampusCare · Smart Lost &amp; Found</span><span>Built for a safer, more connected campus.</span></footer>
</main>
<script>
(function(){
 const radios=document.querySelectorAll('input[name="type"]');
 const section=document.getElementById('verification-section');
 function update(){if(!section)return;const found=document.querySelector('input[name="type"]:checked')?.value==='found';section.classList.toggle('section-disabled',!found);section.querySelectorAll('input').forEach(i=>{i.disabled=!found;if(!found)i.value='';});}
 radios.forEach(r=>r.addEventListener('change',update));update();
})();
</script>
</body></html>
