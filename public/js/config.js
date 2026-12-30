import { CONFIG_DATA } from './configData.js';

// Dice Resolution configuration.
//
// The values from dice_resolution_config.yaml arrive via configData.js, a
// file generated from that YAML at server startup (see
// lib/dice_resolution/config_js_generator.rb) — the YAML stays the single
// source of truth. Tests construct DiceConfig with overrides to exercise
// other values.
export class DiceConfig {
  constructor(overrides = {}) {
    Object.assign(this, CONFIG_DATA, overrides);
  }

  get maximumDiceCount() {
    return this.minimumDiceCount + this.diceCountRange - 1;
  }

  static default() {
    return new DiceConfig();
  }
}
