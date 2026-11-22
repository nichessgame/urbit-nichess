<template>
  <v-app>
    <v-app-bar
      app
      :class="['site-app-bar', { 'mobile-scrolled': !isAtTop, 'menu-open': drawer }]"
      color="transparent"
      elevation="0"
      scroll-behavior="collapse"
      scroll-threshold="1"
    >

      <v-container class="nav-container d-flex align-center">
        <v-app-bar-nav-icon
          :aria-expanded="drawer"
          :aria-label="drawer ? 'Close navigation' : 'Open navigation'"
          class="mobile-menu-button d-sm-none"
          :icon="drawer ? '$close' : '$menu'"
          @click="drawer = !drawer"
        />

        <router-link class="brand-link" to="/">Nichess</router-link>

        <div class="desktop-nav d-none d-sm-flex ml-auto">
          <v-btn to="/games" :active="false" class="nav-link" variant="text">
            Games
            <span v-if="pendingCount > 0" class="nav-badge">{{ pendingCount }}</span>
          </v-btn>
          <v-btn to="/faq" :active="false" class="nav-link" variant="text">FAQ</v-btn>
          <v-btn to="/rules" :active="false" class="nav-link" variant="text">Rules</v-btn>
          <v-btn to="/tools" :active="false" class="nav-link" variant="text">Tools</v-btn>
          <v-btn :active="false" class="nav-link donate-link" to="/donate" variant="text">Donate</v-btn>
        </div>
      </v-container>
    </v-app-bar>

    <v-navigation-drawer
      v-model="drawer"
      location="top"
      temporary
      class="mobile-drawer d-sm-none"
    >
      <v-list class="mobile-nav-list">
        <v-list-item
          to="/games"
          :active="false"
          class="mobile-play-item"
          @click="drawer = false"
        >
          <v-list-item-title>
            Games
            <span v-if="pendingCount > 0" class="nav-badge">{{ pendingCount }}</span>
          </v-list-item-title>
        </v-list-item>
        <v-list-item
          title="FAQ"
          to="/faq"
          :active="false"
          class="mobile-nav-item"
        />
        <v-list-item
          title="Rules"
          to="/rules"
          :active="false"
          class="mobile-nav-item"
        />
        <v-list-item
          title="Tools"
          to="/tools"
          :active="false"
          class="mobile-nav-item"
        />

        <v-list-item
          :active="false"
          class="mobile-nav-item mobile-donate-item"
          title="Donate"
          to="/donate"
          @click="drawer = false"
        />
      </v-list>
    </v-navigation-drawer>

    <div v-if="urbit.status === 'error'" class="connection-error" role="alert">
      <v-icon icon="$mdiAlertCircle" size="18" />
      <span>{{ urbit.error }}</span>
    </div>

    <router-view />

    <v-snackbar
      v-model="showNotice"
      class="site-snackbar"
      location="bottom"
      :timeout="5000"
    >
      {{ notice?.text }}
      <template #actions>
        <v-btn
          v-if="notice?.gameId"
          class="snackbar-action"
          variant="text"
          @click="openNoticeGame"
        >
          Open
        </v-btn>
        <v-btn
          v-else-if="notice?.kind === 'challenge'"
          class="snackbar-action"
          variant="text"
          to="/games"
          @click="showNotice = false"
        >
          View
        </v-btn>
      </template>
    </v-snackbar>
  </v-app>
</template>

<script setup>
import { computed, ref, watch, onBeforeUnmount, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useUrbitStore } from '@/stores/urbit'
import { isMyTurn } from '@/lib/games'

const drawer = ref(false)
const isAtTop = ref(true)
const urbit = useUrbitStore()
const route = useRoute()
const router = useRouter()

const notice = ref(null)
const showNotice = ref(false)

// Challenges waiting for an answer and games waiting for our move
const pendingCount = computed(() => {
  return urbit.incoming.filter(c => !c.accepting).length +
    urbit.activeGames.filter(game => isMyTurn(game, urbit.ship)).length
})

watch(() => urbit.notice, (next) => {
  if (!next) return
  const viewingGame = route.name === 'games' && route.params.gameId === next.gameId
  // A game we accepted opens by itself
  if (next.kind === 'start' && urbit.awaitingGame === next.gameId) {
    urbit.awaitingGame = null
    router.push({ name: 'games', params: { gameId: next.gameId } })
    return
  }
  // The game page already shows what happens in its game
  if (viewingGame) return
  notice.value = next
  showNotice.value = true
})

function openNoticeGame() {
  showNotice.value = false
  router.push({ name: 'games', params: { gameId: notice.value.gameId } })
}

function updateScrollState() {
  isAtTop.value = window.scrollY <= 0
  if (!isAtTop.value) drawer.value = false
}

onMounted(() => {
  updateScrollState()
  urbit.connect()
  window.addEventListener('scroll', updateScrollState, { passive: true })
})

onBeforeUnmount(() => {
  window.removeEventListener('scroll', updateScrollState)
})
</script>

<style scoped>
.site-app-bar {
  background: transparent !important;
  transition: transform 180ms ease, opacity 180ms ease, background-color 200ms ease;
}

.nav-container {
  max-width: min(100% - 32px, 1120px);
  padding: 0;
}

.brand-link {
  color: var(--site-text-muted);
  font-size: 0.92rem;
  font-weight: 700;
  letter-spacing: 0;
  line-height: 1;
  margin-right: 30px;
  text-decoration: none;
  text-transform: uppercase;
}

.brand-link:hover {
  color: var(--site-text-strong);
}

.desktop-nav {
  align-items: center;
  gap: 8px;
}

.nav-link {
  color: var(--site-text-muted);
  font-size: 0.9rem;
  font-weight: 700;
  letter-spacing: 0;
  min-height: 40px;
  min-width: auto;
  padding: 0 14px;
  text-transform: uppercase;
}

.nav-link:hover {
  background: rgba(255, 255, 255, 0.035);
  color: var(--site-text-strong);
}

.donate-link {
  color: var(--site-gold);
}

.donate-link:hover {
  background: rgba(242, 201, 76, 0.06);
  color: var(--site-gold-hover);
}

/* Number of challenges and games waiting for us, in the health points gold */
.nav-badge {
  background: var(--site-gold);
  border-radius: 999px;
  color: #101318;
  display: inline-block;
  font-size: 0.72rem;
  font-weight: 700;
  line-height: 18px;
  margin-left: 6px;
  min-width: 18px;
  padding: 0 5px;
  text-align: center;
}

.mobile-menu-button {
  color: var(--site-text-strong);
  margin-right: 8px;
}

.site-app-bar.menu-open {
  background: #121212 !important;
}

/* Mobile menu: a panel that drops down from under the app bar */
.mobile-drawer {
  background: #121212;
  border-bottom: 1px solid rgba(255, 255, 255, 0.08);
  box-shadow: 0 16px 32px rgba(0, 0, 0, 0.45);
  height: auto !important;
  transition-property: box-shadow, transform, visibility, opacity;
}

/*
 * Vuetify hides a closed top drawer by shifting it up by its width prop,
 * which doesn't match this panel's auto height, so hide it explicitly.
 */
.mobile-drawer:not(.v-navigation-drawer--active) {
  opacity: 0;
  transform: translateY(-8px) !important;
  visibility: hidden;
}

.v-application :deep(.v-navigation-drawer__scrim) {
  opacity: 0.6;
}

.mobile-nav-list {
  background: transparent;
  display: grid;
  gap: 2px;
  padding: 8px 12px 16px;
}

.mobile-play-item,
.mobile-nav-item {
  border-radius: 6px;
  color: var(--site-text-muted);
  min-height: 48px;
}

.mobile-play-item :deep(.v-list-item-title),
.mobile-nav-item :deep(.v-list-item-title) {
  font-size: 0.92rem;
  font-weight: 700;
  letter-spacing: 0;
  text-transform: uppercase;
}

.mobile-play-item:hover,
.mobile-nav-item:hover {
  background: rgba(255, 255, 255, 0.06);
  color: #ffffff;
}

.mobile-donate-item {
  border-top: 1px solid rgba(255, 255, 255, 0.06);
  border-radius: 0 0 6px 6px;
  color: var(--site-gold);
  margin-top: 6px;
}

.mobile-donate-item:hover {
  background: rgba(242, 201, 76, 0.06);
  color: var(--site-gold-hover);
}

.connection-error {
  align-items: center;
  background: var(--site-error-bg);
  border: 1px solid var(--site-error-border);
  border-radius: 6px;
  color: var(--site-error);
  display: flex;
  font-size: 0.9rem;
  gap: 8px;
  margin: 72px auto 0;
  padding: 10px 14px;
  width: min(100% - 32px, 940px);
}

.site-snackbar :deep(.v-snackbar__wrapper) {
  background: #1a1c21;
  border: 1px solid rgba(255, 255, 255, 0.08);
  border-radius: 8px;
  color: var(--site-text-strong);
}

.snackbar-action.v-btn {
  color: var(--site-gold);
  font-weight: 700;
  letter-spacing: 0;
  text-transform: none;
}

@media (max-width: 599px) {
  .site-app-bar.mobile-scrolled {
    opacity: 0;
    pointer-events: none;
    transform: translateY(-100%);
  }

  .nav-container {
    max-width: min(100% - 24px, 1120px);
  }

  .brand-link {
    margin-right: 0;
  }
}
</style>
