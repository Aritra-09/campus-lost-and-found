-- WARNING: running this file erases and recreates the lostfound tables.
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

INSERT INTO users(name,email,password_hash,role) VALUES('Aisha','aisha@campus.test','100000:75b2c12c93990da10424a8ec9e58f6b9:e9681d8c6f18fa3cde38a75b47d826feba89129b51fd81c9c66060bbd1147a75','student');
INSERT INTO users(name,email,password_hash,role) VALUES('Rahul','rahul@campus.test','100000:d370744b3b2192c3ef2315ccf1bd5144:2a9d51ba7029e700c1951fdfd41ac18c8eeb0773f55cf1a60c8e9383c1ed8e73','student');
INSERT INTO users(name,email,password_hash,role) VALUES('Priya','priya@campus.test','100000:2eedd38dd05b72023c9980f5df493e3a:1568cb648f8c55606d460a5417331bf0709f6587e29de58c2269188d2078e384','student');
INSERT INTO users(name,email,password_hash,role) VALUES('Admin','admin@campus.test','100000:8e464cf730c55fe3308d88a15c492ef1:6acd074abe67aa010169ed31ce8dd71cb356fc2467a9b65de23b88362d969524','admin');
INSERT INTO item_report(report_id,user_id,report_type,item_name,category,location,event_date,description) VALUES(1,1,'lost','Black leather wallet','Accessories','Library','2026-12-10','Black leather wallet with a brown stitched edge');
INSERT INTO item_history(report_id,status,action_by) VALUES(1,'Reported',1);
INSERT INTO item_report(report_id,user_id,report_type,item_name,category,location,event_date,description) VALUES(2,2,'found','Leather wallet','Accessories','Reading Room','2026-12-10','Black leather wallet, brown stitching');
INSERT INTO item_history(report_id,status,action_by) VALUES(2,'Reported',2);
INSERT INTO ownership_question(report_id,question,answer_hash) VALUES(2,'What photo is inside?','100000:63b8ebad641be5fd6b8eba4cd2448b75:339fc1f70614c744af7af6cb938e539b08850b9915bb86fe5974dda5c7c27416');
INSERT INTO ownership_question(report_id,question,answer_hash) VALUES(2,'Which bank card is inside?','100000:57619097ea4e2790d60557070deebf35:90db08170bc345ca03c8a6aeae8a61a9aac07f90e551dcafd8f62904c07c9643');
INSERT INTO item_report(report_id,user_id,report_type,item_name,category,location,event_date,description) VALUES(3,2,'lost','Blue water bottle','Other','Gym','2026-12-11','Blue steel bottle with stickers');
INSERT INTO item_history(report_id,status,action_by) VALUES(3,'Reported',2);
INSERT INTO item_report(report_id,user_id,report_type,item_name,category,location,event_date,description) VALUES(4,3,'found','Steel bottle','Other','Sports Ground','2026-12-11','Blue steel water bottle, has stickers');
INSERT INTO item_history(report_id,status,action_by) VALUES(4,'Reported',3);
INSERT INTO ownership_question(report_id,question,answer_hash) VALUES(4,'What is on the biggest sticker?','100000:262f83701b53f07abf13aacee35eef45:231d54df09611cafd9589a265e85cdb5d4796b8b9063cbc3935b655e6514158d');
INSERT INTO item_report(report_id,user_id,report_type,item_name,category,location,event_date,description) VALUES(5,3,'lost','Scientific calculator','Electronics','Lecture Hall','2026-12-08','Grey Casio calculator with scratched cover');
INSERT INTO item_history(report_id,status,action_by) VALUES(5,'Reported',3);
INSERT INTO item_report(report_id,user_id,report_type,item_name,category,location,event_date,description) VALUES(6,1,'found','Casio calculator','Electronics','Computer Lab','2026-12-09','Grey Casio scientific calculator');
INSERT INTO item_history(report_id,status,action_by) VALUES(6,'Reported',1);
INSERT INTO ownership_question(report_id,question,answer_hash) VALUES(6,'What initials are on the back?','100000:aa8c10485ca6348faa17210925352f36:3142cc38e3778efcfb4e4f4950ff5122ea9ea0629768cca7df4bbc0ac9ef9b83');
INSERT INTO item_report(report_id,user_id,report_type,item_name,category,location,event_date,description) VALUES(7,1,'lost','Red backpack','Bags','Canteen','2026-12-12','Red backpack with a keychain');
INSERT INTO item_history(report_id,status,action_by) VALUES(7,'Reported',1);
INSERT INTO item_report(report_id,user_id,report_type,item_name,category,location,event_date,description) VALUES(8,3,'found','Red bag','Bags','Food Court','2026-12-12','Red backpack with keychain on the zip');
INSERT INTO item_history(report_id,status,action_by) VALUES(8,'Reported',3);
INSERT INTO ownership_question(report_id,question,answer_hash) VALUES(8,'What shape is the keychain?','100000:65697fc730aa9673f7df76e29b467943:e88da57a5d93f565c521d7bd19eff14242867f1645a967aa0d7d0808c965ff1e');
INSERT INTO item_report(report_id,user_id,report_type,item_name,category,location,event_date,description) VALUES(9,2,'lost','College ID card','Documents','Main Gate','2026-12-14','ID card on a green lanyard');
INSERT INTO item_history(report_id,status,action_by) VALUES(9,'Reported',2);
INSERT INTO item_report(report_id,user_id,report_type,item_name,category,location,event_date,description) VALUES(10,1,'found','Umbrella','Other','Parking','2026-12-05','Black folding umbrella');
INSERT INTO item_history(report_id,status,action_by) VALUES(10,'Reported',1);
INSERT INTO ownership_question(report_id,question,answer_hash) VALUES(10,'What colour is the strap?','100000:e38f980081395b9290f1f9c1b0858e2d:b75b416221cf67bc4f0730455a1c292406dcf931b81b800f1a6275996596363c');
INSERT INTO item_report(report_id,user_id,report_type,item_name,category,location,event_date,description) VALUES(11,2,'found','Earbuds case','Electronics','Library','2026-12-13','White wireless earbuds case');
INSERT INTO item_history(report_id,status,action_by) VALUES(11,'Reported',2);
INSERT INTO ownership_question(report_id,question,answer_hash) VALUES(11,'What mark is on the lid?','100000:1d8da19699228bed817d921f5c47143f:199f1cdc6febf92e0979a8d09bb089461c4bbad258c95d61d82586ef8bcd4b68');
INSERT INTO item_report(report_id,user_id,report_type,item_name,category,location,event_date,description) VALUES(12,3,'lost','Lab notebook','Stationery','Computer Lab','2026-12-15','Green spiral notebook with Java notes');
INSERT INTO item_history(report_id,status,action_by) VALUES(12,'Reported',3);
