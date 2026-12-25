<template>
  <div class="challenge-form">
    <div class="form-row">
      <v-text-field
        ref="input"
        v-model="opponent"
        label="Ship"
        placeholder="~sampel-palnet"
        variant="outlined"
        density="compact"
        hide-details
        autocomplete="off"
        spellcheck="false"
        class="opponent-input"
        @keydown.enter="sendChallenge"
      />
      <v-btn
        class="site-button-secondary"
        variant="flat"
        size="small"
        :loading="sending"
        @click="sendChallenge"
      >
        Challenge
      </v-btn>
    </div>

    <div class="option-row" role="radiogroup" aria-label="Play as">
      <span class="option-label">Play as</span>
      <button
        v-for="option in colorOptions"
        :key="option.value"
        :class="['site-option', 'small-option', { 'site-option-selected': myColor === option.value }]"
        type="button"
        role="radio"
        :aria-checked="myColor === option.value"
        @click="myColor = option.value"
      >
        <img v-if="option.image" :src="option.image" alt="" class="color-piece" />
        <v-icon v-else icon="$mdiShuffleVariant" size="18" />
        {{ option.label }}
      </button>
    </div>

    <div v-if="SHOW_VARIANTS" class="option-row" role="radiogroup" aria-label="Version">
      <span class="option-label">Version</span>
      <button
        v-for="option in VARIANTS"
        :key="option.id"
        :class="['site-option', 'small-option', { 'site-option-selected': variant === option.id }]"
        type="button"
        role="radio"
        :aria-checked="variant === option.id"
        @click="variant = option.id"
      >
        {{ option.label }}
      </button>
    </div>

    <!-- A link game, for friends who aren't on Urbit -->
    <div class="invite-section">
      <div class="invite-text">Friends not on Urbit? Send them a link instead.</div>
      <div class="option-row" role="radiogroup" aria-label="Guests">
        <span class="option-label">Guests</span>
        <button
          v-for="option in guestOptions"
          :key="option.value"
          :class="['site-option', 'small-option', { 'site-option-selected': guests === option.value }]"
          type="button"
          role="radio"
          :aria-checked="guests === option.value"
          @click="guests = option.value"
        >
          {{ option.label }}
        </button>
      </div>
      <div v-if="guests === 'one'" class="option-row" role="radiogroup" aria-label="Guest plays">
        <span class="option-label">Guest plays</span>
        <button
          v-for="option in colorOptions"
          :key="option.value"
          :class="['site-option', 'small-option', { 'site-option-selected': guestColor === option.value }]"
          type="button"
          role="radio"
          :aria-checked="guestColor === option.value"
          @click="guestColor = option.value"
        >
          <img v-if="option.image" :src="option.image" alt="" class="color-piece" />
          <v-icon v-else icon="$mdiShuffleVariant" size="18" />
          {{ option.label }}
        </button>
      </div>
      <div class="invite-actions">
        <v-btn
          class="site-button-secondary"
          variant="flat"
          size="small"
          prepend-icon="$mdiLinkVariant"
          :loading="inviting"
          @click="createInvite"
        >
          {{ guests === 'one' ? 'Create link' : 'Create links' }}
        </v-btn>
      </div>
    </div>

    <div v-if="message.text" :class="['form-message', `message-${message.type}`]" role="status">
      {{ message.text }}
    </div>
  </div>
</template>

<script setup>
import { computed, nextTick, ref } from 'vue'
import { useAppStore } from '@/stores/app'
import { useUrbitStore } from '@/stores/urbit'
import { normalizeShip } from '@/lib/games'
import { DEFAULT_VARIANT, SHOW_VARIANTS, VARIANTS } from '@/lib/variants'
import whiteKing from '@/assets/wK.svg'
import blackKing from '@/assets/bk.svg'

const appStore = useAppStore()
const urbit = useUrbitStore()

const input = ref(null)
const opponent = ref('')
const variant = ref(DEFAULT_VARIANT)
const message = ref({ text: '', type: 'info' })
const sending = ref(false)
const inviting = ref(false)
// A link game: 'one' guest plays guestColor against us, 'two' play each other
const guests = ref('one')
const guestColor = ref('random')

const guestOptions = [
  { value: 'one', label: 'One' },
  { value: 'two', label: 'Two' },
]

const colorOptions = [
  { value: 'white', label: 'White', image: whiteKing },
  { value: 'black', label: 'Black', image: blackKing },
  { value: 'random', label: 'Random', image: null },
]

const myColor = computed({
  get: () => appStore.selectedColor,
  set: value => appStore.setColor(value),
})

// Prefills the opponent (e.g. for a rematch) and focuses the form
async function start(who = '') {
  if (who) opponent.value = who
  message.value = { text: '', type: 'info' }
  await nextTick()
  input.value?.focus()
}

defineExpose({ start })

async function sendChallenge() {
  if (sending.value) return
  message.value = { text: '', type: 'info' }
  const who = normalizeShip(opponent.value)
  if (!who) {
    message.value = { text: 'Enter the name of the ship you want to play, e.g. ~sampel-palnet.', type: 'error' }
    return
  }
  if (who === urbit.ship) {
    message.value = { text: 'You can\'t challenge your own ship.', type: 'error' }
    return
  }

  sending.value = true
  try {
    await urbit.challenge(who, variant.value, myColor.value)
    message.value = { text: `Challenge sent to ${who}.`, type: 'success' }
    opponent.value = ''
  } catch (err) {
    console.error('Challenge failed:', err)
    message.value = { text: 'Unable to send the challenge. Check the ship name and try again.', type: 'error' }
  } finally {
    sending.value = false
  }
}

// A link game, it opens with its links once the ship starts it
async function createInvite() {
  if (inviting.value) return
  message.value = { text: '', type: 'info' }
  inviting.value = true
  // The agent takes our color, the opposite of the guest's
  const ours = { white: 'black', black: 'white', random: 'random' }[guestColor.value]
  try {
    await urbit.invite(variant.value, ours, guests.value)
  } catch (err) {
    console.error('Invite failed:', err)
    message.value = { text: 'Unable to create the game.', type: 'error' }
  } finally {
    inviting.value = false
  }
}
</script>

<style scoped>
.challenge-form {
  background: var(--board-subpanel-bg);
  border: 1px solid var(--board-panel-border);
  border-radius: 6px;
  display: grid;
  gap: 10px;
  padding: 12px;
}

.form-row {
  align-items: center;
  display: flex;
  gap: 8px;
}

.opponent-input {
  flex: 1;
}

.option-row {
  align-items: center;
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
}

.option-label {
  color: var(--site-text-subtle);
  font-size: 0.75rem;
  font-weight: 500;
  letter-spacing: 0.06em;
  margin-right: 4px;
  text-transform: uppercase;
}

.small-option {
  font-size: 0.85rem;
  gap: 6px;
  min-height: 32px;
  padding: 0 10px;
}

.color-piece {
  height: 20px;
  width: 20px;
}

.invite-section {
  border-top: 1px solid var(--board-panel-border);
  display: grid;
  gap: 10px;
  padding-top: 10px;
}

.invite-actions {
  display: flex;
  justify-content: flex-end;
}

.invite-text {
  color: var(--site-text-muted);
  font-size: 13px;
}

.form-message {
  font-size: 13px;
}

.message-success {
  color: var(--site-success);
}

.message-error {
  color: var(--site-error);
}
</style>
