import {ref, computed, onMounted, onBeforeUnmount} from 'vue';

export interface AdminNotification {
  id: string;
  category: 'membership' | 'education' | 'rsvp' | 'order';
  source_id: string;
  title: string;
  destination: string;
  created_at: string;
}

export function useAdminNotifications() {
  const {$supabase} = useNuxtApp();
  const {user} = useAuth();
  const notifications = ref<AdminNotification[]>([]);
  const readIds = ref<string[]>([]);
  const loading = ref(false);
  const error = ref('');
  let interval: ReturnType<typeof setInterval> | null = null;
  let disposed = false;

  const unreadCount = computed(() => notifications.value.filter((n) => !readIds.value.includes(n.id)).length);

  async function refresh() {
    if (!user.value || disposed) return;
    loading.value = true;
    const [feed, reads] = await Promise.all([
      $supabase.from('admin_notifications').select('id,category,source_id,title,destination,created_at')
        .order('created_at', {ascending: false}).limit(100),
      $supabase.from('admin_notification_reads').select('notification_id').eq('user_id', user.value.id),
    ]);
    if (feed.error || reads.error) {
      error.value = 'Notifications are unavailable. Please check that the database migration is installed.';
      console.error('[admin notifications]', feed.error ?? reads.error);
    } else if (!disposed) {
      notifications.value = (feed.data ?? []) as AdminNotification[];
      readIds.value = (reads.data ?? []).map((r: any) => String(r.notification_id));
      error.value = '';
    }
    loading.value = false;
  }

  async function markRead(id: string) {
    if (!user.value || readIds.value.includes(id)) return;
    const {error: insertError} = await $supabase.from('admin_notification_reads')
      .upsert({notification_id: id, user_id: user.value.id}, {onConflict: 'notification_id,user_id'});
    if (insertError) {
      error.value = 'Could not mark notification as read.';
      console.error('[mark notification read]', insertError);
      return;
    }
    readIds.value = [...readIds.value, id];
  }

  onMounted(() => {
    disposed = false;
    void refresh();
    interval = setInterval(() => { void refresh(); }, 30000);
  });
  onBeforeUnmount(() => {
    disposed = true;
    if (interval) clearInterval(interval);
  });

  return {notifications, unreadCount, readIds, loading, error, refresh, markRead};
}
