// Deploy as Supabase Edge Function "send-admin-notification".
// Trigger from admin_notifications INSERT using a Supabase Database Webhook.
// Configure secret RESEND_API_KEY and optionally NESFM_ADMIN_EMAIL.
// Default recipient is the organization's official inbox.
import {serve} from 'https://deno.land/std@0.168.0/http/server.ts';

const email = Deno.env.get('NESFM_ADMIN_EMAIL') || 'fmnepalisociety@gmail.com';
const apiKey = Deno.env.get('RESEND_API_KEY');
const labels: Record<string, string> = {
  membership: 'Membership application',
  education: 'Nepali Pathshala registration',
  rsvp: 'Event RSVP',
  order: 'Merchandise order',
};

serve(async (req) => {
  try {
    if (req.method !== 'POST') return new Response('Method not allowed', {status: 405});
    if (!apiKey) return new Response('Email service not configured', {status: 500});
    // Supabase's database webhook should be protected by the project's
    // edge-function verify_jwt setting or an API-gateway secret.
    const payload = await req.json();
    const record = payload?.record;
    const type = String(payload?.type ?? '').toUpperCase();
    if (type !== 'INSERT' || !record?.id || !labels[record.category]) {
      return Response.json({skipped: true});
    }

    const title = labels[record.category];
    const path = String(record.destination || '/admin');
    if (!path.startsWith('/admin/') && path !== '/admin') return Response.json({skipped: true});
    // Don't put submission details in email; admins can review behind login.
    const url = 'https://fmnepali.org' + path;
    const response = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {'Content-Type': 'application/json', Authorization: 'Bearer ' + apiKey},
      body: JSON.stringify({
        from: 'NeSFM Notifications <noreply@fmnepali.org>',
        to: [email],
        subject: 'NeSFM: New ' + title,
        html: '<div style="font-family:Arial,sans-serif;max-width:520px;margin:auto">' +
          '<h2>New ' + title + '</h2><p>A new form was submitted on the NeSFM website.</p>' +
          '<p><a href="' + url + '">Review in the admin dashboard</a></p>' +
          '<p style="color:#64748b">This notification contains no personal registration details.</p></div>',
      }),
    });
    if (!response.ok) {
      console.error('Resend delivery failed', response.status, await response.text());
      return Response.json({error: 'Email delivery failed'}, {status: 502});
    }
    return Response.json({success: true});
  } catch (err) {
    console.error('Notification webhook error', err);
    return Response.json({error: 'Webhook processing failed'}, {status: 500});
  }
});
