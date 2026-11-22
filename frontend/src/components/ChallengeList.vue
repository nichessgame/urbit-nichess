<template>
  <div class="challenge-sections">
    <section>
      <div class="challenge-heading">Received</div>
      <div v-if="incoming.length === 0" class="no-challenges">No challenges</div>
      <div v-else class="challenge-list">
        <div v-for="challenge in incoming" :key="challenge.id" class="challenge-item">
          <div class="challenge-info">
            <span class="challenge-ship" :title="challenge.challenger">{{ cite(challenge.challenger) }}</span>
            <span class="challenge-detail">
              you play {{ otherColor(challenge.color) }}<template v-if="SHOW_VARIANTS">, {{ variantLabel(challenge) }}</template>
            </span>
            <span v-if="!isVariantSupported(challenge.variant)" class="challenge-warning">
              update Nichess to play this version
            </span>
          </div>
          <div class="challenge-actions">
            <span v-if="challenge.accepting" class="challenge-status">accepting...</span>
            <template v-else>
              <v-btn
                class="site-button-secondary"
                variant="flat"
                size="small"
                :disabled="busy.has(challenge.id) || !isVariantSupported(challenge.variant)"
                @click="run(challenge.id, urbit.accept)"
              >
                Accept
              </v-btn>
              <v-btn
                class="site-button-secondary"
                variant="flat"
                size="small"
                :disabled="busy.has(challenge.id)"
                @click="run(challenge.id, urbit.decline)"
              >
                Decline
              </v-btn>
            </template>
          </div>
        </div>
      </div>
    </section>

    <section>
      <div class="challenge-heading">Sent</div>
      <div v-if="outgoing.length === 0" class="no-challenges">No challenges</div>
      <div v-else class="challenge-list">
        <div v-for="challenge in outgoing" :key="challenge.id" class="challenge-item">
          <div class="challenge-info">
            <span class="challenge-ship" :title="challenge.challenged">{{ cite(challenge.challenged) }}</span>
            <span class="challenge-detail">
              you play {{ challenge.color }}<template v-if="SHOW_VARIANTS">, {{ variantLabel(challenge) }}</template>
            </span>
          </div>
          <div class="challenge-actions">
            <span class="challenge-status">waiting</span>
            <v-btn
              class="site-button-secondary"
              variant="flat"
              size="small"
              :disabled="busy.has(challenge.id)"
              @click="run(challenge.id, urbit.cancel)"
            >
              Cancel
            </v-btn>
          </div>
        </div>
      </div>
    </section>

    <div v-if="error" class="challenge-error" role="alert">{{ error }}</div>
  </div>
</template>

<script setup>
import { computed, reactive, ref } from 'vue'
import { useUrbitStore } from '@/stores/urbit'
import { cite, otherColor } from '@/lib/games'
import { SHOW_VARIANTS, getVariant, isVariantSupported } from '@/lib/variants'

const urbit = useUrbitStore()
const busy = reactive(new Set())
const error = ref('')

const byDate = (a, b) => b.sent - a.sent
const incoming = computed(() => [...urbit.incoming].sort(byDate))
const outgoing = computed(() => [...urbit.outgoing].sort(byDate))

function variantLabel(challenge) {
  return getVariant(challenge.variant)?.label ?? challenge.variant
}

async function run(id, action) {
  error.value = ''
  busy.add(id)
  try {
    await action(id)
  } catch (err) {
    console.error(err)
    error.value = 'That didn\'t work, the challenge may have changed. Try again.'
  } finally {
    busy.delete(id)
  }
}
</script>

<style scoped>
.challenge-sections {
  display: grid;
  gap: 16px;
}

.challenge-heading {
  color: var(--site-text-subtle);
  font-size: 0.75rem;
  font-weight: 700;
  letter-spacing: 0.06em;
  margin-bottom: 8px;
  text-transform: uppercase;
}

.no-challenges {
  color: var(--site-text-subtle);
  font-size: 14px;
  padding: 4px 0;
}

.challenge-list {
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.challenge-item {
  align-items: center;
  background: var(--board-row-bg);
  border-radius: 6px;
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  justify-content: space-between;
  padding: 8px 8px 8px 14px;
}

.challenge-info {
  align-items: center;
  display: flex;
  flex-wrap: wrap;
  gap: 4px 12px;
  min-width: 0;
}

.challenge-ship {
  color: var(--site-text-strong);
  font-family: var(--site-font-mono);
  font-size: 14px;
  font-weight: 700;
}

.challenge-detail,
.challenge-status {
  color: var(--site-text-muted);
  font-size: 13px;
}

.challenge-warning {
  color: var(--site-warning);
  font-size: 13px;
}

.challenge-actions {
  align-items: center;
  display: flex;
  gap: 8px;
  margin-left: auto;
}

.challenge-error {
  color: var(--site-error);
  font-size: 13px;
}
</style>
