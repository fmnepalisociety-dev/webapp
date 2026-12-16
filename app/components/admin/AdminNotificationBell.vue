<template>
  <div class="admin-notifications">
    <button type="button" class="bell" aria-label="View admin notifications"
      :aria-expanded="opened" @click="opened = !opened">
      <font-awesome-icon :icon="['fas', 'bell']" />
      <span v-if="unreadCount" class="count">{{ unreadCount > 99 ? '99+' : unreadCount }}</span>
    </button>
    <section v-if="opened" class="panel" aria-label="Recent form submissions">
      <div class="panel-head">
        <strong>New submissions</strong>
        <button type="button" class="refresh" @click="refresh">Refresh</button>
      </div>
      <p v-if="error" class="error">{{ error }}</p>
      <p v-else-if="loading && !notifications.length" class="empty">Loading notifications…</p>
      <p v-else-if="!notifications.length" class="empty">No recent submissions.</p>
      <ul v-else>
        <li v-for="note in notifications" :key="note.id">
          <NuxtLink :to="note.destination" class="item" :class="{unread: !readIds.includes(note.id)}"
            @click="openNotification(note.id)">
            <span class="item-title">{{ note.title }}</span>
            <small>{{ new Date(note.created_at).toLocaleString() }}</small>
          </NuxtLink>
        </li>
      </ul>
    </section>
  </div>
</template>

<script setup lang="ts">
const {notifications, unreadCount, readIds, loading, error, refresh, markRead} = useAdminNotifications();
const opened = ref(false);
function openNotification(id: string) {
  void markRead(id);
  opened.value = false;
}
</script>

<style scoped>
.admin-notifications { position: relative; display: inline-block; }
.bell { background: #fff; border: 1px solid #cbd5e1; border-radius: .5rem; padding: .55rem .8rem; color: #1e293b; cursor: pointer; font-size: 1.1rem; }
.count { margin-left: .35rem; color: #fff; background: #dc2626; border-radius: 999px; padding: .1rem .4rem; font-size: .75rem; font-weight: bold; }
.panel { position: absolute; right: 0; top: 100%; margin-top: .5rem; background: #fff; color: #1e293b; width: min(350px, 85vw); border: 1px solid #cbd5e1; border-radius: .6rem; box-shadow: 0 10px 32px #0002; z-index: 100; overflow: hidden; }
.panel-head { display: flex; justify-content: space-between; align-items: center; padding: .85rem; border-bottom: 1px solid #e2e8f0; }
.refresh { background: none; color: #2563eb; border: 0; cursor: pointer; }
ul { list-style: none; padding: 0; margin: 0; max-height: 390px; overflow: auto; }
li + li { border-top: 1px solid #e2e8f0; }
.item { display: flex; flex-direction: column; padding: .75rem .9rem; color: inherit; text-decoration: none; }
.item:hover, .item.unread { background: #eff6ff; }
.item-title { font-weight: 600; }
small { color: #64748b; margin-top: .2rem; }
.empty, .error { margin: 0; padding: 1rem; }
.error { color: #b91c1c; }
</style>
