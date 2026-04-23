-- ============================================================
-- Article Tracker Pro — MySQL Schema (v2)
-- Compatible with MySQL 8.0+ and MariaDB 10.5+
-- Run in: phpMyAdmin, MySQL Workbench, or mysql CLI
-- ============================================================

CREATE DATABASE IF NOT EXISTS article_tracker
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

USE article_tracker;

-- ─── MAIN TABLE ──────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS article_submissions (

  -- Core
  id                  CHAR(36)      NOT NULL DEFAULT (UUID()),
  created_at          DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at          DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP
                                    ON UPDATE CURRENT_TIMESTAMP,

  -- Basic Info
  client_name         VARCHAR(255)  DEFAULT NULL,
  website_name        VARCHAR(255)  NOT NULL DEFAULT '',
  email               VARCHAR(255)  DEFAULT NULL,
  website_link        TEXT          DEFAULT NULL,
  content_type        ENUM('Blog','SEO','Copy','Script') DEFAULT NULL,
  priority            ENUM('Low','Medium','High')        DEFAULT NULL,
  word_count          VARCHAR(50)   DEFAULT NULL,
  deadline            VARCHAR(50)   DEFAULT NULL,

  -- Draft Stage
  draft_link          TEXT          DEFAULT NULL,
  draft_status        ENUM('Not Started','In Progress',
                           'Ready for Review','Needs Revision') DEFAULT NULL,

  -- QA & Editing
  qa_status           ENUM('Pending QA','In QA','Approved','Rejected') DEFAULT NULL,
  qa_notes            TEXT          DEFAULT NULL,

  -- Ownership
  writer              VARCHAR(255)  DEFAULT NULL,
  editor              VARCHAR(255)  DEFAULT NULL,

  -- Submission & Publishing
  submission_date     DATE          DEFAULT NULL,
  published_link      TEXT          DEFAULT NULL,
  publication_status  ENUM('Submitted','Accepted','Published','Declined') DEFAULT NULL,

  -- Payment
  rate                VARCHAR(100)  DEFAULT NULL,
  total_payment       DECIMAL(10,2) DEFAULT NULL,
  payment_status      ENUM('Pending','Invoiced','Paid') DEFAULT NULL,

  -- Legacy / Extra
  payment             VARCHAR(100)  DEFAULT NULL,
  topics              TEXT          DEFAULT NULL,
  requirements        TEXT          DEFAULT NULL,
  tips                TEXT          DEFAULT NULL,
  template            TEXT          DEFAULT NULL,
  status              ENUM('Open','Closed','Submitted','Accepted',
                           'Rejected','Pending') DEFAULT 'Open',

  PRIMARY KEY (id),

  -- Indexes for fast filtering
  INDEX idx_updated         (updated_at DESC),
  INDEX idx_created         (created_at DESC),
  INDEX idx_draft_status    (draft_status),
  INDEX idx_qa_status       (qa_status),
  INDEX idx_pub_status      (publication_status),
  INDEX idx_pay_status      (payment_status),
  INDEX idx_priority        (priority),
  INDEX idx_content_type    (content_type)

) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


-- ─── SAMPLE DATA ─────────────────────────────────────────────
-- Remove this block in production.
INSERT INTO article_submissions
  (client_name, website_name, website_link, email,
   content_type, priority, word_count, deadline,
   draft_status, draft_link,
   qa_status, qa_notes,
   writer, editor,
   publication_status, submission_date, published_link,
   rate, total_payment, payment_status,
   topics, requirements)
VALUES
  ('TechCrunch','TechCrunch','https://techcrunch.com','tips@techcrunch.com',
   'Blog','High','1500','2025-05-01',
   'In Progress','https://docs.google.com/document/d/example1',
   'Pending QA', NULL,
   'Jane Smith','Alex Johnson',
   'Submitted','2025-04-15', NULL,
   '$0.10/word', 150.00,'Pending',
   'AI, startup funding','800-1500 words, no affiliate links'),

  ('Smashing Magazine','Smashing Magazine','https://smashingmagazine.com','editors@smashingmagazine.com',
   'SEO','Medium','2000','2025-04-28',
   'Ready for Review','https://docs.google.com/document/d/example2',
   'In QA','Check heading hierarchy. Add one more real-world example in section 3.',
   'Jane Smith','Alex Johnson',
   'Accepted','2025-04-10',NULL,
   '$200 flat',200.00,'Invoiced',
   'CSS, web performance','Technical depth required, code examples mandatory'),

  ('HubSpot Blog','HubSpot Blog','https://blog.hubspot.com','guest@hubspot.com',
   'Copy','Low','1200',NULL,
   'Not Started',NULL,
   NULL,NULL,
   'Jane Smith',NULL,
   NULL,NULL,NULL,
   '$150 flat',150.00,'Pending',
   'marketing, email campaigns', NULL);


-- ─── USEFUL VIEWS ────────────────────────────────────────────

-- Pipeline summary by draft status
CREATE OR REPLACE VIEW v_pipeline_summary AS
SELECT
  draft_status,
  COUNT(*) AS article_count,
  SUM(total_payment) AS total_value
FROM article_submissions
GROUP BY draft_status;

-- Payment report
CREATE OR REPLACE VIEW v_payment_report AS
SELECT
  client_name,
  writer,
  rate,
  total_payment,
  payment_status,
  publication_status,
  submission_date,
  updated_at
FROM article_submissions
ORDER BY updated_at DESC;

-- QA queue (articles needing QA attention)
CREATE OR REPLACE VIEW v_qa_queue AS
SELECT
  client_name,
  website_name,
  draft_status,
  qa_status,
  qa_notes,
  writer,
  editor,
  priority,
  draft_link,
  updated_at
FROM article_submissions
WHERE qa_status IN ('Pending QA','In QA')
   OR draft_status = 'Needs Revision'
ORDER BY
  CASE priority WHEN 'High' THEN 1 WHEN 'Medium' THEN 2 ELSE 3 END,
  updated_at DESC;


-- ─── UPGRADE FROM v1 ─────────────────────────────────────────
-- Only run if migrating from the original v1 schema.
/*
ALTER TABLE article_submissions
  ADD COLUMN IF NOT EXISTS client_name        VARCHAR(255) DEFAULT NULL AFTER updated_at,
  ADD COLUMN IF NOT EXISTS content_type       ENUM('Blog','SEO','Copy','Script') DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS priority           ENUM('Low','Medium','High') DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS draft_link         TEXT DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS draft_status       ENUM('Not Started','In Progress',
                                                'Ready for Review','Needs Revision') DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS qa_status          ENUM('Pending QA','In QA','Approved','Rejected') DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS qa_notes           TEXT DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS writer             VARCHAR(255) DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS editor             VARCHAR(255) DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS submission_date    DATE DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS published_link     TEXT DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS publication_status ENUM('Submitted','Accepted',
                                                'Published','Declined') DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS rate               VARCHAR(100) DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS total_payment      DECIMAL(10,2) DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS payment_status     ENUM('Pending','Invoiced','Paid') DEFAULT NULL,
  ADD INDEX idx_draft_status (draft_status),
  ADD INDEX idx_qa_status    (qa_status),
  ADD INDEX idx_pub_status   (publication_status),
  ADD INDEX idx_pay_status   (payment_status),
  ADD INDEX idx_priority     (priority),
  ADD INDEX idx_content_type (content_type);

-- Migrate old status to publication_status
UPDATE article_submissions
  SET publication_status = status
  WHERE status IN ('Submitted','Accepted')
    AND publication_status IS NULL;
*/
