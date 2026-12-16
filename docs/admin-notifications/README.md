# NeSFM admin form notifications

This feature sends an admin dashboard notification for each new membership
application, Nepali Pathshala registration, event RSVP and merchandise order.
It separately sends a **minimal** email to fmnepalisociety@gmail.com.

## Deployment checklist

1. In Supabase SQL Editor, run `docs/admin-notifications/schema.sql`.
   This adds the notification feed, per-admin read receipts, and the four
   AFTER INSERT triggers. These are database-side, so failed email delivery
   never prevents a successful public registration.
2. In Supabase Edge Functions, deploy `send-admin-notification` from
   `docs/admin-notifications/send-admin-notification.ts`.
3. Set the function's `RESEND_API_KEY` secret to the **existing** Resend key.
   Set `NESFM_ADMIN_EMAIL=fmnepalisociety@gmail.com` if desired.
4. Add a Supabase Database Webhook:
   - Table: public.admin_notifications
   - Event: INSERT
   - Type: Supabase Edge Function
   - Function: send-admin-notification
5. Secure the webhook/function invocation. Do not leave an unauthenticated
   email-sending function publicly invokable. Follow your Supabase project's
   webhook authentication setup (verify JWT or a protected gateway).
6. Confirm Resend has verified `fmnepali.org` for sending from
   `noreply@fmnepali.org`.
7. Merge and deploy the Nuxt app PR after confirming the SQL migration runs.

## Behavior

- Admin bell is available in the admin layout and checks every 30 seconds.
- Badge shows unread count; clicking an item marks it read for **that admin**
  and opens the existing admin review page.
- The last 100 notifications are returned, newest first.
- Database row security prevents anonymous users from reading the feed.
- Email contains only submission category and secure admin link. It does
  not include names, phone numbers, children's information or payment data.

## Security notes

The current project uses Supabase Auth for admin route protection.
If other non-admin users are ever allowed to sign in, tighten the RLS policies
to an explicit admin role or admin_users table before enabling their accounts.
The source table's RLS and review permissions should remain restricted.
Do not add service role keys or Resend credentials to Nuxt public config.

## Verification

Use test submissions in each form category and confirm:
- submission succeeds;
- a single notification row exists (database unique constraint prevents duplicates);
- admin bell count increases and links to correct review page;
- notification becomes read after clicking and remains read after refresh;
- official inbox receives **one** short alert per form;
- a simulated email failure leaves the original submission intact.
