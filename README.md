# RedGold Cyberware Overhaul — v1.2.2

by **RedGoldLabs** · [Source on GitHub](https://github.com/RedGoldLabs/RedGold-Cyberware-Overhaul) · MIT License

**PC only** (Steam / GOG / Epic). Mods like this cannot run on Xbox or PlayStation consoles. Keyboard and controller are both supported on PC.

Makes cyberware bonus stats bigger, scale with your build, and actually change when you upgrade.
Every feature can be switched or tuned in game: **Settings → Mods → RedGold Cyberware**.

## What it does

Vanilla background: each implant carries a hidden "stats shard" that holds its bonus stat(s).
Factory implants have a fixed shard (same 2–3 stats forever). With the Chipware Connoisseur
perk you can swap it for a random shard rolled from a pool. Vanilla random values are tiny
(e.g. +1% crit chance max) and the choices only change after you buy an upgrade.

| Feature | Setting | Default | When it applies |
|---|---|---|---|
| **Stronger rolls**: strength of random (rolled) bonus stats; x3 = the RedGold calibration below | x1 – x5 | x3 | Live, including rolls you already have |
| **Factory bonus strength**: strength of the fixed bonus stats implants come with; 100% = the calibration below | 0 – 200 % (never below vanilla) | 100 % | Live |
| **Attunement scaling**: each implant's bonus stats grow by N% per point of the attribute *that implant* is attuned to (Body, Reflexes, Tech, Intelligence or Cool) | 0 – 5 % | 2 % | Live; follows your attribute points |
| **Build weighting**: upgrade choice 2 favours stats for your highest attribute, choice 3 for your second highest | on/off | on | New rolls |
| **New choices every time**: the upgrade choices re-roll each time you open the upgrade screen | on/off | on | Immediately |
| **Paid reroll**: press **R** (keyboard) or **Y / Triangle** (controller) in the ripperdoc upgrade popup to reroll its choices for eddies | on/off, 0 – 50,000 €$, key R/T/G/F/Z/off, button Y/R3/D-pad Up/D-pad Down/off | on, 5,000 €$, R, Y | Immediately |
| **Rolls keep growing**: upgrade choice 1 keeps your exact roll (same stats, never lower) and can be a stronger copy of it. It stays the same on every reroll | on/off | on | Next upgrade |
| **Fixed implants can switch**: implants with their factory bonus get upgrade choices even without Chipware Connoisseur (not operating systems) | on/off | on | Next upgrade |

### Value calibration (v1.1)

`final = vanilla × category factor × tier step × (random: roll multiplier | factory: strength) × (1 + attunement% × attribute)`

Tier step: Common 0.5, Uncommon 0.65, Rare 0.8, Epic 0.9, Legendary 1.0, plus 0.05 per "+".
Targets for one implant, before attunement (random shards: a good roll at x3):

| Stat type | Tier 4 (Epic) | Tier 5 (Legendary) |
|---|---|---|
| Health | about +19 | +23 to +25 |
| Armor | about +13 | +16 to +18 |
| Crit Chance | about +2.7% | +3.3 to 3.6% |
| Crit Damage | about +8% | +9.5 to 10.5% |
| Damage % (melee, quickhack, explosion, elemental, DoT, headshot, conditional damage) | about +6.6% | +8 to 8.8% |
| Ricochet, mitigation, crit vs electrocuted | about +4% | +4.8 to 5.3% |
| Utility (reload, ADS, recoil, carry, visibility, RAM, regen, stealth hit, resistances) | 2.7× vanilla | 3 to 3.3× vanilla |

Random rolls keep their spread: a weak roll lands lower and a perfect roll higher. RedGold never lowers a bonus below its vanilla value, whatever the sliders say.

**Stat routing:** some bonus stats never reach your character in vanilla. Stealth Hit Damage is the known case: the implants hold it, but the player's value stays 0. RedGold detects this for every stat and applies the full modded value to your character.

Notes:
- Implant tooltips and the ripperdoc upgrade choices show the modded value of each bonus stat.
- The 2.5 Glamdoc hand-cyberware customization is cosmetic and is not touched. RedGold uses the game's own stats-shard slot, which Glamdoc already copies when it swaps arm items, so the two work together.
- Reroll: press **R**, or **Y / Triangle** on a controller, while an upgrade popup is open. The popup hint shows the key for the input you are using, plus the cost. The key can be changed in the settings (needs Codeware). The CET hotkey **Reroll upgrade choices** (CET overlay → Bindings) also works, with or without Codeware.

## Requirements (what it was built and tested against)

| | Version |
|---|---|
| Cyberpunk 2077 | 2.5 (exe 3.0.88.46235) |
| Cyber Engine Tweaks | 1.38.1 |
| RED4ext | 1.31.1 (loads redscript) |
| redscript | **0.5.32**. Do not use 1.0.x yet: it currently breaks Codeware |
| Native Settings UI | 1.97 (optional: without it RedGold runs with saved/default settings) |
| Codeware | 1.21.6 (optional, recommended: enables the default reroll key; without it, use the CET hotkey) |

TweakXL and ArchiveXL are **not** required.

## Pairs well with

- **[Perkware](https://www.nexusmods.com/cyberpunk2077/mods/29611)**: code-checked, no conflicts found (separate mod slots, no overlapping replaced methods). Not yet tested in-game together. Attunement bonuses from both mods stack on low-tier implants.
- **The 2.5 Glamdoc hand-cyberware customization** (base game). It is cosmetic, and RedGold works alongside it.
- **Mods that add new implants**, as long as those implants use the game's standard stats-shard slot: RedGold scales them automatically. Implants without a stats shard are left untouched.

## Files

```
r6/scripts/RedGoldCyberwareOverhaul/RedGold.Data.reds       stat tables and helpers
r6/scripts/RedGoldCyberwareOverhaul/RedGold.Core.reds       settings and live bonus system (#1, #2, stat routing)
r6/scripts/RedGoldCyberwareOverhaul/RedGold.Calibration.reds value calibration (categories, targets, tier steps)
r6/scripts/RedGoldCyberwareOverhaul/RedGold.Tooltips.reds    tooltips and upgrade choices show modded values
r6/scripts/RedGoldCyberwareOverhaul/RedGold.Input.reds       default reroll key (uses Codeware when installed)
r6/scripts/RedGoldCyberwareOverhaul/RedGold.Ripperdoc.reds  upgrade hooks (#3 weighting, #4 partial, #5, #6)
bin/x64/plugins/cyber_engine_tweaks/mods/RedGoldCyberwareOverhaul/init.lua   settings page
```

No vanilla game file is edited, and since 1.2.2 RedGold makes no TweakDB changes at all.
Your settings are saved in `bin/x64/plugins/cyber_engine_tweaks/mods/RedGoldCyberwareOverhaul/settings.txt`.

## Install

Close the game and back up your saves first. Then drag `RedGold_Cyberware_Overhaul_v1.2.2.zip` into Vortex → Mods, enable it, and click Deploy.

## Uninstall

1. Optional, to see exactly what goes away: turn **Enable RedGold** off, load your save and check your stats.
2. In Vortex, disable or remove the mod and click Deploy. You can also delete the two folders listed above by hand.
3. Delete `settings.txt` if the CET mod folder is left behind.

What happens to your save:
- The live bonuses (stronger rolls, attunement scaling) are never written to the save, so they disappear right away.
- Upgrades you made keep the stat shard you picked. RedGold only ever installs the game's own shard items, so the save stays valid.
- If you used 1.2.1 or older: random stats rolled while RedGold was installed may change when you update or uninstall, because those versions edited the game's random-stat pools (see 1.2.2 in the changelog).

## Changelog

All versions were tested on Cyberpunk 2077 2.5 with the framework versions listed above.

- **1.2.2**: Fixed two bugs reported on Nexus.
  - Removed the **Bigger pool** option. It rewrote the game's shared random-stat pools in memory, and the game reads every random stats shard against those pools, so implants rolled before RedGold was installed could change stats or lose them.
  - Upgrade choice 1 ("keep current roll") is now always the same roll. It has the same stats as your current shard and never a lower value, and it stays the same when you reopen the screen or reroll.
  - With **Rolls keep growing**, choice 1 can still be a stronger copy of your roll, but only if every stat matches.
- **1.2.1**: Fixed a script compile error in 1.2.0 (a true/false comparison the game's script compiler rejects). Every build is now checked with the same compiler the game uses.
- **1.2.0** (withdrawn, failed to compile in game): Reroll works out of the box: press **R** on keyboard or **Y / Triangle** on a controller in the upgrade popup. Key and button are selectable; needs Codeware. The CET hotkey still works. The hint shows the controller button or the key, depending on the input you are using. The current-implant card in the upgrade popup now shows modded values like the options. The reroll hint moved away from the Upgrade button.

- **1.1.1**: The reroll hint in the upgrade popup is plain text ("Reroll choices (5,000 €$): press your RedGold hotkey"); the "[INVALID INPUT]" icon is gone. Bonuses never drop below their vanilla value, including Factory strength at 0% and low-tier random rolls at x1.

- **1.1.0**: New value calibration (table above), with per-stat categories and tier steps, so upgrades visibly grow. New **Factory bonus strength** slider. Roll multiplier default is now x3. Tooltips and upgrade choices show modded values. Stat routing applies bonuses that vanilla never passes to the player, such as Stealth Hit Damage. The reroll is now the CET hotkey, and the popup shows a text hint. Debug logging is off by default. Saved settings from 1.0.x are migrated once: roll multiplier goes to x3 and debug turns off.

- **1.0.3**: Reroll can now be triggered with a CET hotkey ("Reroll upgrade choices", set it in CET → Bindings). Mouse clicks on the Reroll button are matched by the clicked widget. The button hint now shows the mouse icon.

- **1.0.2**: Fixed RedGold never finding the player, so roll multiplier and attunement bonuses now apply. The player is looked up directly instead of through the attach event. Reroll is now a clickable button, and its key moved from Drop item (which never reaches the popup) to Unequip.

- **1.0.1**: Fixed the roll multiplier and attunement scaling having no effect (bonuses now go straight onto the player's stats). Fixed the reroll key doing nothing (menus fire it on key release). Fixed "New choices every time" showing the same choices (the seed now advances by 1,000 per opening). Added a **Debug logging** switch (on by default in this build).
- **1.0.0**: First release.

## Known issues

- Saves played with 1.2.1 or older: see the 1.2.2 changelog. Random stats rolled while the old pool option was on may look different after updating.

## Troubleshooting

- **Logs:** `r6/logs/redscript_rCURRENT.log` (script compile), and with **Debug logging** on, the CET console and `cyber_engine_tweaks/mods/RedGoldCyberwareOverhaul/RedGoldCyberwareOverhaul.log`.
- **"could not reach RedGoldSystem":** the redscript part did not compile. Check the redscript log.
