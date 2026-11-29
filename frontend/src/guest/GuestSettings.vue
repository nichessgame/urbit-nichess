<template>
  <button aria-label="Board settings" title="Board settings" class="board-button" type="button" @click="open">
    <slot />
  </button>

  <!-- The same settings as components/BoardSettingsButton.vue, without Vuetify -->
  <dialog ref="dialog" class="settings-dialog" aria-labelledby="settings-title" @click.self="close">
    <div class="settings-header">
      <h2 id="settings-title" class="settings-title">Board settings</h2>
      <button aria-label="Close board settings" class="settings-close" type="button" @click="close">
        <svg class="icon" viewBox="0 0 24 24" aria-hidden="true"><path :d="mdiClose" /></svg>
      </button>
    </div>

    <div class="settings-body">
      <section class="settings-section">
        <label for="text-style" class="settings-label">Text style</label>
        <select id="text-style" v-model="selectedPointsTextTheme" class="settings-select">
          <option v-for="theme in POINTS_TEXT_THEMES" :key="theme.value" :value="theme.value">
            {{ theme.title }}
          </option>
        </select>
      </section>

      <section class="settings-section">
        <div class="settings-label">Display</div>

        <div class="toggle-row">
          <div class="toggle-label">
            <svg class="icon" viewBox="0 0 24 24" aria-hidden="true"><path :d="mdiLightningBolt" /></svg>
            <span>Ability points</span>
          </div>
          <SiteSwitch
            :model-value="appStore.abilityPointsVisible"
            aria-label="Ability points"
            @update:model-value="appStore.setAbilityPointsVisible"
          />
        </div>

        <div class="toggle-row">
          <div class="toggle-label">
            <svg class="icon" viewBox="0 0 24 24" aria-hidden="true">
              <path :d="appStore.soundEnabled ? mdiVolumeHigh : mdiVolumeOff" />
            </svg>
            <span>Sound</span>
          </div>
          <SiteSwitch
            :model-value="appStore.soundEnabled"
            aria-label="Sound"
            @update:model-value="toggleSound"
          />
        </div>
      </section>

      <button class="flip-button" type="button" @click="emit('flip-board')">
        <svg class="icon" viewBox="0 0 24 24" aria-hidden="true"><path :d="mdiRotate3dVariant" /></svg>
        Flip board
      </button>
    </div>
  </dialog>
</template>

<script setup>
import { computed, ref } from 'vue'
import { mdiClose, mdiLightningBolt, mdiRotate3dVariant, mdiVolumeHigh, mdiVolumeOff } from '@mdi/js'
import { POINTS_TEXT_THEMES, useAppStore } from '@/stores/app'
import MoveSound from '@/assets/Move.ogg'
import SiteSwitch from '@/components/SiteSwitch.vue'

const emit = defineEmits(['flip-board'])
const appStore = useAppStore()
const dialog = ref(null)

const selectedPointsTextTheme = computed({
  get: () => appStore.selectedPointsTextTheme,
  set: theme => appStore.setPointsTextTheme(theme),
})

function open() {
  dialog.value.showModal()
}

function close() {
  dialog.value.close()
}

function toggleSound(enabled) {
  const wasDisabled = !appStore.soundEnabled
  appStore.setSoundEnabled(enabled)

  if (wasDisabled && appStore.soundEnabled) {
    new Audio(MoveSound).play().catch(() => {})
  }
}
</script>

<style scoped>
.settings-dialog {
  background: #1a1c21;
  border: 1px solid rgba(255, 255, 255, 0.08);
  border-radius: 12px;
  box-shadow: 0 24px 60px rgba(0, 0, 0, 0.5);
  color: var(--site-text-strong);
  max-width: min(440px, 100% - 32px);
  padding: 0;
  width: 100%;
}

.settings-dialog::backdrop {
  background: rgba(0, 0, 0, 0.6);
}

.settings-header {
  align-items: center;
  display: flex;
  justify-content: space-between;
  padding: 16px 12px 0 22px;
}

.settings-title {
  font-size: 1.2rem;
  font-weight: 700;
  line-height: 1.2;
  margin: 0;
}

.settings-close {
  align-items: center;
  background: none;
  border: 0;
  border-radius: 50%;
  color: var(--site-text-subtle);
  cursor: pointer;
  display: inline-flex;
  height: 36px;
  justify-content: center;
  width: 36px;
}

.settings-close:hover {
  color: #ffffff;
}

.settings-body {
  display: grid;
  gap: 20px;
  padding: 16px 22px 22px;
}

.settings-section {
  display: grid;
  gap: 8px;
}

.settings-label {
  color: var(--site-text-subtle);
  font-size: 0.75rem;
  font-weight: 700;
  letter-spacing: 0.06em;
  text-transform: uppercase;
}

.settings-select {
  background: transparent;
  border: 1px solid rgba(255, 255, 255, 0.38);
  border-radius: 4px;
  color: var(--site-text-strong);
  font: inherit;
  font-size: 1rem;
  min-height: 40px;
  padding: 0 12px;
}

.settings-select option {
  background: #1a1c21;
}

.toggle-row {
  align-items: center;
  display: flex;
  justify-content: space-between;
  min-height: 44px;
}

.toggle-label {
  align-items: center;
  color: var(--site-text);
  display: flex;
  font-size: 0.92rem;
  font-weight: 700;
  gap: 10px;
}

.flip-button {
  align-items: center;
  background: rgba(255, 255, 255, 0.035);
  border: 1px solid rgba(255, 255, 255, 0.09);
  border-radius: 6px;
  color: var(--site-text-strong);
  cursor: pointer;
  display: flex;
  font: inherit;
  font-size: 0.875rem;
  font-weight: 700;
  gap: 8px;
  justify-content: center;
  min-height: 36px;
  width: 100%;
}

.flip-button:hover {
  background: rgba(255, 255, 255, 0.06);
  border-color: rgba(255, 255, 255, 0.16);
  color: #ffffff;
}

.icon {
  fill: currentColor;
  height: 20px;
  width: 20px;
}
</style>
