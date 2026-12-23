import hashlib, os

def h(text):
    salt = os.urandom(16)
    return f"100000:{salt.hex()}:{hashlib.pbkdf2_hmac('sha256', text.encode(), salt, 100000).hex()}"

out = ["""-- WARNING: running this file erases and recreates the lostfound tables.
CREATE DATABASE IF NOT EXISTS lostfound CHARACTER SET utf8mb4;
USE lostfound;
DROP TABLE IF EXISTS admin_action, item_history, verification, claim, ownership_question, item_report, users;
CREATE TABLE users (user_id INT AUTO_INCREMENT PRIMARY KEY, name VARCHAR(80) NOT NULL, email VARCHAR(120) NOT NULL UNIQUE,
  password_hash VARCHAR(200) NOT NULL, role ENUM('student','admin') NOT NULL DEFAULT 'student');
CREATE TABLE item_report (report_id INT AUTO_INCREMENT PRIMARY KEY, user_id INT NOT NULL, report_type ENUM('lost','found') NOT NULL,
  item_name VARCHAR(80) NOT NULL, category VARCHAR(30) NOT NULL, location VARCHAR(40) NOT NULL, event_date DATE NOT NULL,
  description VARCHAR(500) NOT NULL, status VARCHAR(20) NOT NULL DEFAULT 'Reported', FOREIGN KEY (user_id) REFERENCES users(user_id));
CREATE TABLE ownership_question (question_id INT AUTO_INCREMENT PRIMARY KEY, report_id INT NOT NULL, question VARCHAR(200) NOT NULL,
  answer_hash VARCHAR(200) NOT NULL, FOREIGN KEY (report_id) REFERENCES item_report(report_id));
CREATE TABLE claim (claim_id INT AUTO_INCREMENT PRIMARY KEY, report_id INT NOT NULL, lost_report_id INT NOT NULL, claimant_id INT NOT NULL,
  status VARCHAR(20) NOT NULL, submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, INDEX idx_claim_report_claimant (report_id, claimant_id),
  FOREIGN KEY (report_id) REFERENCES item_report(report_id), FOREIGN KEY (lost_report_id) REFERENCES item_report(report_id),
  FOREIGN KEY (claimant_id) REFERENCES users(user_id));
CREATE TABLE verification (verification_id INT AUTO_INCREMENT PRIMARY KEY, claim_id INT NOT NULL, question_id INT NOT NULL,
  given_answer VARCHAR(200) NOT NULL, result BOOLEAN NOT NULL, FOREIGN KEY (claim_id) REFERENCES claim(claim_id),
  FOREIGN KEY (question_id) REFERENCES ownership_question(question_id));
CREATE TABLE item_history (history_id INT AUTO_INCREMENT PRIMARY KEY, report_id INT NOT NULL, status VARCHAR(30) NOT NULL,
  action_by INT NOT NULL, action_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (report_id) REFERENCES item_report(report_id), FOREIGN KEY (action_by) REFERENCES users(user_id));
CREATE TABLE admin_action (action_id INT AUTO_INCREMENT PRIMARY KEY, admin_id INT NOT NULL, claim_id INT NOT NULL,
  decision VARCHAR(20) NOT NULL, remarks VARCHAR(300) NOT NULL, action_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (admin_id) REFERENCES users(user_id), FOREIGN KEY (claim_id) REFERENCES claim(claim_id));
"""]
for name, role in [("Aisha","student"),("Rahul","student"),("Priya","student"),("Admin","admin")]:
    out.append(f"INSERT INTO users(name,email,password_hash,role) VALUES('{name}','{name.lower()}@campus.test','{h('Demo@1234')}','{role}');")
items = [
 (1,'lost','Black leather wallet','Accessories','Library','10','Black leather wallet with a brown stitched edge'),
 (2,'found','Leather wallet','Accessories','Reading Room','10','Black leather wallet, brown stitching'),
 (2,'lost','Blue water bottle','Other','Gym','11','Blue steel bottle with stickers'),
 (3,'found','Steel bottle','Other','Sports Ground','11','Blue steel water bottle, has stickers'),
 (3,'lost','Scientific calculator','Electronics','Lecture Hall','08','Grey Casio calculator with scratched cover'),
 (1,'found','Casio calculator','Electronics','Computer Lab','09','Grey Casio scientific calculator'),
 (1,'lost','Red backpack','Bags','Canteen','12','Red backpack with a keychain'),
 (3,'found','Red bag','Bags','Food Court','12','Red backpack with keychain on the zip'),
 (2,'lost','College ID card','Documents','Main Gate','14','ID card on a green lanyard'),
 (1,'found','Umbrella','Other','Parking','05','Black folding umbrella'),
 (2,'found','Earbuds case','Electronics','Library','13','White wireless earbuds case'),
 (3,'lost','Lab notebook','Stationery','Computer Lab','15','Green spiral notebook with Java notes')]
qa = {2:[('What photo is inside?','dog'),('Which bank card is inside?','sbi')], 4:[('What is on the biggest sticker?','rocket')],
      6:[('What initials are on the back?','pk')], 8:[('What shape is the keychain?','star')],
      10:[('What colour is the strap?','yellow')], 11:[('What mark is on the lid?','heart')]}
for i,(u,t,n,c,l,d,desc) in enumerate(items, 1):
    out.append(f"INSERT INTO item_report(report_id,user_id,report_type,item_name,category,location,event_date,description) VALUES({i},{u},'{t}','{n}','{c}','{l}','2026-12-{d}','{desc}');")
    out.append(f"INSERT INTO item_history(report_id,status,action_by) VALUES({i},'Reported',{u});")
    for q,a in qa.get(i, []):
        out.append(f"INSERT INTO ownership_question(report_id,question,answer_hash) VALUES({i},'{q}','{h(a)}');")
open(os.path.join(os.path.dirname(__file__), 'schema.sql'), 'w').write("\n".join(out) + "\n")
