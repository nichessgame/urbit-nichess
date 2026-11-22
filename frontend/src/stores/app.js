// Utilities
import { defineStore } from 'pinia'

// Board display settings and other per-device preferences, kept in local
// storage with the same keys as the main website. Games are kept on the
// ship instead, see ./urbit.js.

export const POINTS_TEXT_THEMES = [
  { value: 'light-gold-1', title: 'Light Gold 1', description: 'Bright gold labels with a warm outline.' },
  { value: 'light-gold-2', title: 'Light Gold 2', description: 'Bright gold labels with a darker outline.' },
  { value: 'dark-gold-1', title: 'Dark Gold 1', description: 'Darker gold labels with a warm outline.' },
  { value: 'dark-gold-2', title: 'Dark Gold 2', description: 'Darker gold labels with a darker outline.' },
]

export const COLOR_CHOICES = ['white', 'black', 'random']

export const useAppStore = defineStore('app', {
  state: () => ({
    selectedColor: loadColorSetting(),
    selectedPointsTextTheme: loadPointsTextThemeSetting(),
    abilityPointsVisible: loadAbilityPointsVisibleSetting(),
    soundEnabled: loadSoundSetting(),
    analysisData: null,
  }),
  actions: {
    setColor(color) {
      this.selectedColor = COLOR_CHOICES.includes(color) ? color : 'random';
      saveSetting('nichess-urbit-selected-color', this.selectedColor);
    },
    setPointsTextTheme(theme) {
      const nextTheme = POINTS_TEXT_THEMES.some(option => option.value === theme) ? theme : 'dark-gold-2';
      this.selectedPointsTextTheme = nextTheme;
      saveSetting('nichess-points-text-theme', nextTheme);
    },
    setAbilityPointsVisible(visible) {
      this.abilityPointsVisible = visible;
      saveSetting('nichess-ability-points-visible', visible);
    },
    setSoundEnabled(enabled) {
      this.soundEnabled = enabled;
      saveSetting('nichess-sound-enabled', enabled);
    },
    toggleSound() {
      this.setSoundEnabled(!this.soundEnabled);
    },
    setAnalysisData(data) {
      this.analysisData = data
    },
    consumeAnalysisData() {
      const data = this.analysisData
      this.analysisData = null
      return data
    }
  }
})

function loadSetting(key, fallback) {
  try {
    const stored = localStorage.getItem(key);
    return stored !== null ? JSON.parse(stored) : fallback;
  } catch {
    return fallback;
  }
}

function saveSetting(key, value) {
  try {
    localStorage.setItem(key, JSON.stringify(value));
  } catch {
    // Settings just won't be remembered
  }
}

function loadSoundSetting() {
  return loadSetting('nichess-sound-enabled', true);
}

function loadColorSetting() {
  const color = loadSetting('nichess-urbit-selected-color', 'random');
  return COLOR_CHOICES.includes(color) ? color : 'random';
}

function loadPointsTextThemeSetting() {
  const theme = loadSetting('nichess-points-text-theme', 'dark-gold-2');
  return POINTS_TEXT_THEMES.some(option => option.value === theme) ? theme : 'dark-gold-2';
}

function loadAbilityPointsVisibleSetting() {
  return loadSetting('nichess-ability-points-visible', false);
}
