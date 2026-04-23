-- ============================================================
-- Article Submission Tracker — Supabase Schema v2
-- Run this in: Supabase Dashboard → SQL Editor → New Query
-- ============================================================

CREATE TABLE IF NOT EXISTS public.article_submissions (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  created_at       timestamptz NOT NULL DEFAULT now(),
  updated_at       timestamptz NOT NULL DEFAULT now(),

  -- Basic Info
  website_name     text NOT NULL,
  client_name      text,
  email            text NOT NULL,
  website_link     text NOT NULL,

  -- Content Classification
  content_type     text CHECK (content_type IN ('Blog','SEO','Copy','Script')),
  priority         text NOT NULL DEFAULT 'Medium'
                     CHECK (priority IN ('Low','Medium','High')),
  word_count       text,

  -- Submission Status (overall)
  status           text NOT NULL DEFAULT 'Open'
                     CHECK (status IN ('Open','Closed','Submitted','Accepted','Rejected','Pending')),
  deadline         text,

  -- Draft Stage
  draft_link       text,
  draft_status     text NOT NULL DEFAULT 'Not Started'
                     CHECK (draft_status IN ('Not Started','In Progress','Ready for Review','Needs Revision')),

  -- QA / Editing Stage
  qa_status        text NOT NULL DEFAULT 'Pending QA'
                     CHECK (qa_status IN ('Pending QA','In QA','Approved','Rejected')),
  qa_notes         text,

  -- Ownership
  writer           text,
  editor           text,

  -- Submission & Publishing
  submission_date  text,
  published_link   text,
  publication_status text CHECK (publication_status IN ('Submitted','Accepted','Published','Declined')),

  -- Payment (split)
  rate             text,
  total_payment    text,
  payment_status   text NOT NULL DEFAULT 'Pending'
                     CHECK (payment_status IN ('Pending','Invoiced','Paid')),

  -- Details
  requirements     text,
  topics           text,
  tips             text,
  template         text
);

-- ── Migrate existing table ─────────────────────────────────────
-- Uncomment if upgrading from v1 (table already exists):
-- ALTER TABLE public.article_submissions
--   ADD COLUMN IF NOT EXISTS client_name text,
--   ADD COLUMN IF NOT EXISTS content_type text CHECK (content_type IN ('Blog','SEO','Copy','Script')),
--   ADD COLUMN IF NOT EXISTS priority text NOT NULL DEFAULT 'Medium' CHECK (priority IN ('Low','Medium','High')),
--   ADD COLUMN IF NOT EXISTS draft_link text,
--   ADD COLUMN IF NOT EXISTS draft_status text NOT NULL DEFAULT 'Not Started' CHECK (draft_status IN ('Not Started','In Progress','Ready for Review','Needs Revision')),
--   ADD COLUMN IF NOT EXISTS qa_status text NOT NULL DEFAULT 'Pending QA' CHECK (qa_status IN ('Pending QA','In QA','Approved','Rejected')),
--   ADD COLUMN IF NOT EXISTS qa_notes text,
--   ADD COLUMN IF NOT EXISTS writer text,
--   ADD COLUMN IF NOT EXISTS editor text,
--   ADD COLUMN IF NOT EXISTS submission_date text,
--   ADD COLUMN IF NOT EXISTS published_link text,
--   ADD COLUMN IF NOT EXISTS publication_status text CHECK (publication_status IN ('Submitted','Accepted','Published','Declined')),
--   ADD COLUMN IF NOT EXISTS rate text,
--   ADD COLUMN IF NOT EXISTS total_payment text,
--   ADD COLUMN IF NOT EXISTS payment_status text NOT NULL DEFAULT 'Pending' CHECK (payment_status IN ('Pending','Invoiced','Paid'));

-- ── Auto-update updated_at ────────────────────────────────────
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_article_submissions_updated_at ON public.article_submissions;
CREATE TRIGGER trg_article_submissions_updated_at
  BEFORE UPDATE ON public.article_submissions
  FOR EACH ROW EXECUTE PROCEDURE public.set_updated_at();

-- ── Row Level Security ────────────────────────────────────────
ALTER TABLE public.article_submissions ENABLE ROW LEVEL SECURITY;
CREATE POLICY "anon_all" ON public.article_submissions
  FOR ALL TO anon USING (true) WITH CHECK (true);

-- ── Indexes ───────────────────────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_submissions_created      ON public.article_submissions (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_submissions_status       ON public.article_submissions (status);
CREATE INDEX IF NOT EXISTS idx_submissions_draft_status ON public.article_submissions (draft_status);
CREATE INDEX IF NOT EXISTS idx_submissions_qa_status    ON public.article_submissions (qa_status);
CREATE INDEX IF NOT EXISTS idx_submissions_priority     ON public.article_submissions (priority);
CREATE INDEX IF NOT EXISTS idx_submissions_content_type ON public.article_submissions (content_type);
