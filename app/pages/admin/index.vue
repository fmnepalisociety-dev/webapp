<template>
  <div>
    <h1 class="admin-page-title">Dashboard</h1>
    <section class="overview" aria-labelledby="overview-title">
      <div class="overview-heading">
        <h2 id="overview-title">Organization overview</h2>
        <button type="button" :disabled="loading" @click="refresh">Refresh</button>
      </div>
      <div class="metric-grid" :aria-busy="loading">
        <NuxtLink v-for="metric in metrics" :key="metric.key" :to="metric.to" class="metric-card">
          <span>{{ metric.label }}</span>
          <strong>{{ values[metric.key] ?? (loading ? '…' : '—') }}</strong>
          <small>{{ metric.detail }}</small>
        </NuxtLink>
      </div>
      <p v-if="failed" role="status" class="overview-note">Some statistics are unavailable. Refresh to retry.</p>
    </section>
    <div class="admin-cards">
      <NuxtLink to="/admin/events" class="admin-card">
        <font-awesome-icon :icon="['fas', 'calendar-days']" class="admin-card-icon" />
        <span class="admin-card-label">Events</span>
        <span class="admin-card-desc">View events &amp; RSVPs</span>
      </NuxtLink>
      <NuxtLink to="/admin/flyers" class="admin-card">
        <font-awesome-icon :icon="['fas', 'image']" class="admin-card-icon" />
        <span class="admin-card-label">Flyers</span>
        <span class="admin-card-desc">Manage homepage flyers</span>
      </NuxtLink>
      <NuxtLink to="/admin/members" class="admin-card">
        <font-awesome-icon :icon="['fas', 'users']" class="admin-card-icon" />
        <span class="admin-card-label">Members</span>
        <span class="admin-card-desc">Add &amp; edit members</span>
      </NuxtLink>
      <NuxtLink to="/admin/membership" class="admin-card">
        <font-awesome-icon :icon="['fas', 'user-plus']" class="admin-card-icon" />
        <span class="admin-card-label">Membership</span>
        <span class="admin-card-desc">Review applications</span>
      </NuxtLink>
      <NuxtLink to="/admin/products" class="admin-card">
        <font-awesome-icon :icon="['fas', 'bag-shopping']" class="admin-card-icon" />
        <span class="admin-card-label">Wear</span>
        <span class="admin-card-desc">Manage merchandise</span>
      </NuxtLink>
      <NuxtLink to="/admin/banners" class="admin-card">
        <font-awesome-icon :icon="['fas', 'bullhorn']" class="admin-card-icon" />
        <span class="admin-card-label">Banners</span>
        <span class="admin-card-desc">Site notification banners</span>
      </NuxtLink>
      <NuxtLink to="/admin/squad" class="admin-card">
        <font-awesome-icon :icon="['fas', 'futbol']" class="admin-card-icon" />
        <span class="admin-card-label">Squad</span>
        <span class="admin-card-desc">Manage football squad &amp; photos</span>
      </NuxtLink>
      <NuxtLink to="/admin/education" class="admin-card">
        <font-awesome-icon :icon="['fas', 'graduation-cap']" class="admin-card-icon" />
        <span class="admin-card-label">Education</span>
        <span class="admin-card-desc">Programs &amp; Pathsala registrations</span>
      </NuxtLink>
      <NuxtLink to="/admin/campaigns" class="admin-card">
        <font-awesome-icon :icon="['fas', 'bullhorn']" class="admin-card-icon" />
        <span class="admin-card-label">Relief Campaigns</span>
        <span class="admin-card-desc">Private campaign records</span>
      </NuxtLink>
      <NuxtLink v-if="auditUnlocked" to="/admin/audit" class="admin-card">
        <font-awesome-icon :icon="['fas', 'clock-rotate-left']" class="admin-card-icon" />
        <span class="admin-card-label">Audit Log</span>
        <span class="admin-card-desc">Who changed what</span>
      </NuxtLink>
      <!-- TODO: enable when admin CRUD is built
      <NuxtLink to="/admin/committee" class="admin-card">
        <font-awesome-icon :icon="['fas', 'user-tie']" class="admin-card-icon" />
        <span class="admin-card-label">Committee</span>
        <span class="admin-card-desc">Manage committee</span>
      </NuxtLink>
      -->
    </div>
  </div>
</template>

<script setup lang="ts">
import { DEFAULT_SESSION } from "~/composables/useEducationReg";
definePageMeta({ layout: 'admin', middleware: 'auth' });

// Mirrors the layout's hidden Audit Log toggle (unlocked via the corner tap).
const auditUnlocked = ref(false);
onMounted(() => {
  if (localStorage.getItem('nesfm-audit-unlocked') === '1') auditUnlocked.value = true;
});

const {$supabase} = useNuxtApp();
const metrics = [
  {key: 'members', label: 'Registered members', detail: 'All member records', to: '/admin/members'},
  {key: 'pending', label: 'Pending applications', detail: 'New, unpaid, processing or accepted', to: '/admin/membership'},
  {key: 'students', label: 'Confirmed Pathshala students', detail: 'Current configured session', to: '/admin/education-registrations'},
  {key: 'events', label: 'Upcoming events', detail: 'One-time events, including today', to: '/admin/events'},
  {key: 'rsvps', label: 'Upcoming event RSVPs', detail: 'Registration submissions, not attendees', to: '/admin/events'},
  {key: 'education', label: 'Pending education registrations', detail: 'Current session: new, unpaid or processing', to: '/admin/education-registrations'},
] as const;
type MetricKey = typeof metrics[number]['key'];
const values = ref<Partial<Record<MetricKey, number>>>({});
const loading = ref(true);
const failed = ref(false);

async function refresh() {
  loading.value = true;
  failed.value = false;
  values.value = {};
  async function metric(key: MetricKey, task: () => Promise<number>) {
    try { values.value[key] = await task(); }
    catch { failed.value = true; }
  }
  async function count(query: PromiseLike<{count: number | null; error: unknown}>) {
    const result = await query;
    if (result.error || result.count === null) throw new Error('Count unavailable');
    return result.count;
  }
  const today = new Intl.DateTimeFormat('en-CA', {timeZone: 'America/Chicago', year: 'numeric', month: '2-digit', day: '2-digit'}).format(new Date());
  const session = async () => {
    const {data, error} = await $supabase.from('app_config').select('value').eq('key', 'education_current').maybeSingle();
    if (error) throw error;
    const value = data?.value;
    return typeof value === 'string' && value ? value : value?.slug || DEFAULT_SESSION.slug;
  };
  const current = session();
  const upcoming = async () => {
    const ids: string[] = [];
    for (let offset = 0; ; offset += 500) {
      const {data, error} = await $supabase.from('events').select('id,meta').gte('event_date', today).order('id').range(offset, offset + 499);
      if (error) throw error;
      for (const event of data ?? []) if (!event.meta?.recurrence) ids.push(String(event.id));
      if (!data || data.length < 500) return ids;
    }
  };
  const eventIds = upcoming();
  try {
    await Promise.all([
      metric('members', () => count($supabase.from('members').select('id', {count: 'exact', head: true}))),
      metric('pending', () => count($supabase.from('membership_applications').select('id', {count: 'exact', head: true}).in('status', ['new','unpaid','processing','accepted']))),
      metric('education', async () => count($supabase.from('education_registrations').select('id', {count: 'exact', head: true}).eq('session', await current).in('status', ['new','unpaid','processing']))),
      metric('students', async () => {
        const slug = await current;
        let total = 0;
        for (let offset = 0; ; offset += 500) {
          const {data, error} = await $supabase.from('education_registrations').select('responses->children').eq('session', slug).eq('status', 'confirmed').order('id').range(offset, offset + 499);
          if (error) throw error;
          for (const row of data ?? []) {
            if (!Array.isArray(row.children)) throw new Error('Student count unavailable');
            total += row.children.length;
          }
          if (!data || data.length < 500) return total;
        }
      }),
      metric('events', async () => (await eventIds).length),
      metric('rsvps', async () => {
        const ids = await eventIds;
        let total = 0;
        for (let i = 0; i < ids.length; i += 50) total += await count($supabase.from('event_rsvps').select('id', {count: 'exact', head: true}).in('event_id', ids.slice(i, i + 50)));
        return total;
      }),
    ]);
  } finally { loading.value = false; }
}
onMounted(refresh);
</script>

<style scoped>
.admin-page-title {
  font-size: 1.5rem;
  color: #1e293b;
  margin: 0 0 1.5rem;
}

.admin-cards {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(200px, 1fr));
  gap: 1rem;
}

.admin-card {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 0.5rem;
  padding: 1.5rem 1rem;
  background: white;
  border-radius: 0.5rem;
  box-shadow: 0 1px 4px rgba(0, 0, 0, 0.06);
  text-decoration: none;
  color: #1e293b;
  transition: box-shadow 0.15s;
}

.admin-card:hover {
  box-shadow: 0 4px 12px rgba(0, 0, 0, 0.1);
}

.admin-card-icon {
  font-size: 1.75rem;
  color: #0033a0;
}

.admin-card-label {
  font-weight: 700;
  font-size: 1.05rem;
}

.admin-card-desc {
  font-size: 0.8rem;
  color: #64748b;
}

.overview { margin-bottom: 1.75rem; }
.overview-heading { display: flex; align-items: center; justify-content: space-between; gap: 1rem; margin-bottom: .8rem; }
.overview-heading h2 { font-size: 1.1rem; color: #1e293b; margin: 0; }
.overview-heading button { padding: .45rem .8rem; border: 1px solid #cbd5e1; border-radius: .4rem; background: white; color: #0033a0; cursor: pointer; }
.overview-heading button:disabled { opacity: .6; cursor: wait; }
.metric-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(min(100%, 190px), 1fr)); gap: .8rem; }
.metric-card { display: flex; flex-direction: column; gap: .35rem; padding: 1rem; background: white; border-radius: .5rem; border-left: 3px solid #0033a0; box-shadow: 0 1px 4px #00000010; color: #1e293b; text-decoration: none; }
.metric-card:hover, .metric-card:focus-visible { box-shadow: 0 4px 12px #00000020; }
.metric-card span { font-weight: 600; font-size: .85rem; }
.metric-card strong { font-size: 1.8rem; color: #0033a0; }
.metric-card small, .overview-note { font-size: .8rem; color: #64748b; }
</style>
