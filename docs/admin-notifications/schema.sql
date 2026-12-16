-- NeSFM form notifications: database-owned and safe for anonymous form submissions.
-- Apply in Supabase SQL Editor before enabling the admin notification UI.
CREATE TABLE IF NOT EXISTS public.admin_notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  category text NOT NULL CHECK (category IN ('membership','education','rsvp','order')),
  source_id text NOT NULL,
  title text NOT NULL,
  destination text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT admin_notifications_category_source_unique UNIQUE(category,source_id)
);

-- A global "read" state is useful for a shared committee dashboard.
CREATE TABLE IF NOT EXISTS public.admin_notification_reads (
  notification_id uuid NOT NULL REFERENCES public.admin_notifications(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  read_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY(notification_id,user_id)
);

CREATE INDEX IF NOT EXISTS admin_notifications_created_at_idx
  ON public.admin_notifications(created_at DESC);
CREATE INDEX IF NOT EXISTS admin_notification_reads_user_idx
  ON public.admin_notification_reads(user_id);

ALTER TABLE public.admin_notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_notification_reads ENABLE ROW LEVEL SECURITY;

-- Only authenticated administrators can inspect the notification feed.
-- Existing NeSFM admin login relies on Supabase Auth.
REVOKE ALL ON public.admin_notifications FROM anon;
REVOKE ALL ON public.admin_notification_reads FROM anon;
GRANT SELECT ON public.admin_notifications TO authenticated;
GRANT SELECT, INSERT, DELETE ON public.admin_notification_reads TO authenticated;

DROP POLICY IF EXISTS "admin notifications readable by authenticated" ON public.admin_notifications;
CREATE POLICY "admin notifications readable by authenticated" ON public.admin_notifications
FOR SELECT TO authenticated USING (auth.uid() IS NOT NULL);

DROP POLICY IF EXISTS "admin reads visible to self" ON public.admin_notification_reads;
CREATE POLICY "admin reads visible to self" ON public.admin_notification_reads
FOR SELECT TO authenticated USING (user_id = auth.uid());
DROP POLICY IF EXISTS "admin reads creatable by self" ON public.admin_notification_reads;
CREATE POLICY "admin reads creatable by self" ON public.admin_notification_reads
FOR INSERT TO authenticated WITH CHECK (user_id = auth.uid());
DROP POLICY IF EXISTS "admin reads removable by self" ON public.admin_notification_reads;
CREATE POLICY "admin reads removable by self" ON public.admin_notification_reads
FOR DELETE TO authenticated USING (user_id = auth.uid());

-- Avoid exposing submitted personal information in the notification table;
-- link to the existing authenticated admin review pages instead.
CREATE OR REPLACE FUNCTION public.notify_admin_of_form_submission()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER
SET search_path = '' AS $$
DECLARE
  kind text;
  destination_path text;
  summary text;
BEGIN
  IF TG_TABLE_NAME = 'membership_applications' THEN
    kind := 'membership';
    destination_path := '/admin/membership';
    summary := 'New membership application';
  ELSIF TG_TABLE_NAME = 'education_registrations' THEN
    kind := 'education';
    destination_path := '/admin/education-registrations';
    summary := 'New Nepali Pathshala registration';
  ELSIF TG_TABLE_NAME = 'event_rsvps' THEN
    kind := 'rsvp';
    destination_path := '/admin/events/' || NEW.event_id::text || '/rsvps';
    summary := 'New event RSVP';
  ELSIF TG_TABLE_NAME = 'product_orders' THEN
    kind := 'order';
    destination_path := '/admin/products/' || NEW.product_id::text || '/orders';
    summary := 'New merchandise order';
  ELSE
    RETURN NEW;
  END IF;

  INSERT INTO public.admin_notifications(category, source_id, title, destination)
  VALUES(kind, NEW.id, summary, destination_path)
  ON CONFLICT(category,source_id) DO NOTHING;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS nesfm_notify_membership ON public.membership_applications;
CREATE TRIGGER nesfm_notify_membership AFTER INSERT ON public.membership_applications
FOR EACH ROW EXECUTE FUNCTION public.notify_admin_of_form_submission();

DROP TRIGGER IF EXISTS nesfm_notify_education ON public.education_registrations;
CREATE TRIGGER nesfm_notify_education AFTER INSERT ON public.education_registrations
FOR EACH ROW EXECUTE FUNCTION public.notify_admin_of_form_submission();

DROP TRIGGER IF EXISTS nesfm_notify_rsvp ON public.event_rsvps;
CREATE TRIGGER nesfm_notify_rsvp AFTER INSERT ON public.event_rsvps
FOR EACH ROW EXECUTE FUNCTION public.notify_admin_of_form_submission();

DROP TRIGGER IF EXISTS nesfm_notify_order ON public.product_orders;
CREATE TRIGGER nesfm_notify_order AFTER INSERT ON public.product_orders
FOR EACH ROW EXECUTE FUNCTION public.notify_admin_of_form_submission();
