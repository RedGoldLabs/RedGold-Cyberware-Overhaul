// RedGold Cyberware Overhaul - core system
// Holds the settings (pushed from the CET settings page) and applies the
// "Stronger rolls" (#1) and "Attunement scaling" (#2) bonuses at runtime.
//
// v1.0.2: the player is looked up from the game's PlayerSystem on every update instead of
// relying on PlayerPuppet.OnGameAttached (the PlayerSystem is not filled in yet at that point,
// which left RedGold without a player in 1.0.1).
// v1.0.1: bonuses are applied to the PLAYER's stats object. In 1.0.0 they were added to the
// implant item, but the game does not pass later item changes on to the player.
// Modifiers are non-saved, recalculated every 2 seconds and on every settings change,
// so uninstalling removes them cleanly.

public class RedGoldTick extends DelayCallback {
  public let system: wref<RedGoldSystem>;
  public let generation: Int32;

  public func Call() -> Void {
    if IsDefined(this.system) {
      this.system.OnTick(this.generation);
    };
  }
}

public class RedGoldSystem extends ScriptableSystem {
  // Settings (defaults match the CET settings page).
  private let m_enabled: Bool;
  private let m_rollMultiplier: Float;
  private let m_attunementPercent: Float;
  private let m_factoryStrength: Float;
  private let m_buildWeighting: Bool;
  private let m_seedOnOpen: Bool;
  private let m_paidReroll: Bool;
  private let m_rerollCost: Int32;
  private let m_rerollKey: Int32;          // keyboard key code (82 = R), 0 = no default key
  private let m_padKey: Int32;             // controller button (EInputKey, 139 = Y/Triangle), 0 = off
  private let m_keyListener: ref<IScriptable>; // Codeware key listener (null without Codeware)
  private let m_rollsKeepGrowing: Bool;
  private let m_fixedCanSwitch: Bool;
  private let m_debug: Bool;

  // Runtime state.
  private let m_player: wref<GameObject>;
  private let m_generation: Int32;
  private let m_tickRunning: Bool;
  private let m_rerollRequested: Bool;
  private let m_appliedStats: array<gamedataStatType>;
  private let m_appliedValues: array<Float>;
  private let m_appliedMods: array<ref<gameStatModifierData>>;
  private let m_log: array<String>;
  private let m_activePopup: wref<RipperdocTokenPopup>;

  private func OnAttach() -> Void {
    this.m_enabled = true;
    this.m_rollMultiplier = 3.0;
    this.m_attunementPercent = 2.0;
    this.m_factoryStrength = 100.0;
    this.m_buildWeighting = true;
    this.m_seedOnOpen = true;
    this.m_paidReroll = true;
    this.m_rerollCost = 5000;
    this.m_rerollKey = 82;
    this.m_padKey = 139;
    this.m_keyListener = RedGoldCreateKeyListener(this);
    this.m_rollsKeepGrowing = true;
    this.m_fixedCanSwitch = true;
    this.m_debug = false;
  }

  public final static func Get(game: GameInstance) -> ref<RedGoldSystem> {
    return GameInstance.GetScriptableSystemsContainer(game).Get(n"RedGoldSystem") as RedGoldSystem;
  }

  // Called from CET (init.lua) whenever a setting changes and when a save loads.
  public final func ApplySettings(enabled: Bool, rollMultiplier: Float, attunementPercent: Float, factoryStrength: Float, buildWeighting: Bool, seedOnOpen: Bool, paidReroll: Bool, rerollCost: Int32, rerollKey: Int32, padKey: Int32, rollsKeepGrowing: Bool, fixedCanSwitch: Bool, debug: Bool) -> Void {
    this.m_enabled = enabled;
    this.m_rollMultiplier = ClampF(rollMultiplier, 1.0, 5.0);
    this.m_attunementPercent = ClampF(attunementPercent, 0.0, 5.0);
    this.m_factoryStrength = ClampF(factoryStrength, 0.0, 200.0);
    this.m_buildWeighting = buildWeighting;
    this.m_seedOnOpen = seedOnOpen;
    this.m_paidReroll = paidReroll;
    this.m_rerollCost = Max(rerollCost, 0);
    this.m_rerollKey = Max(rerollKey, 0);
    this.m_padKey = Max(padKey, 0);
    this.m_rollsKeepGrowing = rollsKeepGrowing;
    this.m_fixedCanSwitch = fixedCanSwitch;
    this.m_debug = debug;
    this.Log("settings received: enabled=" + BoolToString(enabled) + " rollMult=x" + FloatToString(this.m_rollMultiplier)
      + " attunement=" + FloatToString(this.m_attunementPercent) + "% factory=" + FloatToString(this.m_factoryStrength) + "% weighting=" + BoolToString(buildWeighting)
      + " seedOnOpen=" + BoolToString(seedOnOpen) + " reroll=" + BoolToString(paidReroll) + " (" + IntToString(this.m_rerollCost) + ")"
      + " growth=" + BoolToString(rollsKeepGrowing) + " fixedSwitch=" + BoolToString(fixedCanSwitch)
      + " key=" + IntToString(this.m_rerollKey) + " pad=" + IntToString(this.m_padKey) + " keyListener=" + BoolToString(IsDefined(this.m_keyListener))
      + " player=" + BoolToString(IsDefined(this.m_player)));
    this.Recalculate(true);
  }

  public final func IsEnabled() -> Bool { return this.m_enabled; }
  public final func BuildWeighting() -> Bool { return this.m_enabled && this.m_buildWeighting; }
  public final func SeedOnOpen() -> Bool { return this.m_enabled && this.m_seedOnOpen; }
  public final func PaidReroll() -> Bool { return this.m_enabled && this.m_paidReroll; }
  public final func RerollCost() -> Int32 { return this.m_rerollCost; }
  public final func RerollKeyCode() -> Int32 { return this.m_rerollKey; }

  public final func RollsKeepGrowing() -> Bool { return this.m_enabled && this.m_rollsKeepGrowing; }
  public final func FixedCanSwitch() -> Bool { return this.m_enabled && this.m_fixedCanSwitch; }
  public final func DebugEnabled() -> Bool { return this.m_debug; }

  public final func RequestReroll() -> Void { this.m_rerollRequested = true; }

  // The open ripperdoc upgrade popup (set while it shows the reroll button), for the CET hotkey.
  public final func SetActivePopup(popup: ref<RipperdocTokenPopup>) -> Void { this.m_activePopup = popup; }

  public final func ClearActivePopup(popup: ref<RipperdocTokenPopup>) -> Void {
    if this.m_activePopup == popup {
      this.m_activePopup = null;
    };
  }

  public final func PadKeyCode() -> Int32 { return this.m_padKey; }
  public final func HasKeyListener() -> Bool { return IsDefined(this.m_keyListener); }

  public final static func IsPadKey(code: Int32) -> Bool { return code >= 136 && code <= 155; }

  public final static func PadButtonName(code: Int32) -> String {
    switch code {
      case 139: return "Y / Triangle";
      case 147: return "R3";
      case 142: return "D-pad Up";
      case 143: return "D-pad Down";
    };
    return "the reroll button";
  }

  // True if the player last used a controller (the game tracks this itself).
  public final func UsingController() -> Bool {
    let player: ref<GameObject> = this.m_player;
    if !IsDefined(player) {
      player = GameInstance.GetPlayerSystem(this.GetGameInstance()).GetLocalPlayerMainGameObject();
    };
    return IsDefined(player) && player.PlayerLastUsedPad();
  }

  // Text for the popup hint: the controller button on a controller, the key on keyboard, else the CET hotkey.
  public final func RerollKeyText(usingPad: Bool) -> String {
    if IsDefined(this.m_keyListener) {
      if usingPad && this.m_padKey > 0 {
        return RedGoldSystem.PadButtonName(this.m_padKey);
      };
      if !usingPad && this.m_rerollKey >= 65 && this.m_rerollKey <= 90 {
        return StrChar(this.m_rerollKey);
      };
    };
    return "your RedGold hotkey";
  }

  // Key listener: refresh the popup hint when the input device changes.
  public final func OnInputDevice(usingPad: Bool) -> Void {
    if IsDefined(this.m_activePopup) {
      this.m_activePopup.RedGoldRefreshHint(usingPad);
    };
  }

  public final func PopupOpen() -> Bool { return IsDefined(this.m_activePopup); }

  public final func TriggerReroll() -> Bool {
    return this.TriggerRerollFrom("CET hotkey");
  }

  public final func TriggerRerollFrom(source: String) -> Bool {
    if !IsDefined(this.m_activePopup) {
      if NotEquals(source, "default key") {
        this.Log("reroll " + source + ": no upgrade popup open");
      };
      return false;
    };
    this.m_activePopup.RedGoldDoReroll(source);
    return true;
  }

  public final func ConsumeRerollRequest() -> Bool {
    let requested: Bool = this.m_rerollRequested;
    this.m_rerollRequested = false;
    return requested;
  }

  // ---- debug log (CET pulls this and prints it to the console + RedGold log file) ----

  public final func Log(msg: String) -> Void {
    if !this.m_debug {
      return;
    };
    if ArraySize(this.m_log) > 0 && Equals(this.m_log[ArraySize(this.m_log) - 1], msg) {
      return;
    };
    if ArraySize(this.m_log) >= 400 {
      ArrayErase(this.m_log, 0);
    };
    ArrayPush(this.m_log, msg);
  }

  public final func TakeLog() -> String {
    let text: String = "";
    let i: Int32 = 0;
    while i < ArraySize(this.m_log) {
      text += this.m_log[i] + "\n";
      i += 1;
    };
    ArrayClear(this.m_log);
    return text;
  }

  // ---- lifecycle -------------------------------------------------------

  // Finds the current player. A different player object (new save loaded, game restarted)
  // has a fresh stats object, so previously applied modifiers are simply forgotten.
  private final func ResolvePlayer() -> Bool {
    let player: ref<GameObject> = GameInstance.GetPlayerSystem(this.GetGameInstance()).GetLocalPlayerMainGameObject();
    if !IsDefined(player) {
      if IsDefined(this.m_player) {
        this.ForgetApplied();
        this.m_player = null;
      };
      return false;
    };
    if !IsDefined(this.m_player) || this.m_player != player {
      this.ForgetApplied();
      this.m_player = player;
      this.Log("player found - bonus updates running");
      this.EnsureTick();
      this.Recalculate(true);
    };
    return true;
  }

  // Called by the PlayerPuppet hook and by CET every 2 seconds, as a safety net.
  public final func EnsurePlayer() -> Bool {
    this.EnsureTick();
    return this.ResolvePlayer();
  }

  public final func HasPlayer() -> Bool { return IsDefined(this.m_player); }

  public final func OnPlayerAttached() -> Void {
    // New session: start a fresh tick chain (older chains stop because their generation is stale).
    this.m_generation += 1;
    this.m_tickRunning = false;
    this.m_rerollRequested = false;
    this.EnsureTick();
    this.ResolvePlayer();
  }

  public final func Stop() -> Void {
    this.m_generation += 1;
    this.m_tickRunning = false;
    this.ForgetApplied();
    this.m_player = null;
  }

  private final func EnsureTick() -> Void {
    if this.m_tickRunning {
      return;
    };
    this.m_tickRunning = true;
    this.ScheduleTick();
  }

  private final func ScheduleTick() -> Void {
    let tick: ref<RedGoldTick> = new RedGoldTick();
    tick.system = this;
    tick.generation = this.m_generation;
    GameInstance.GetDelaySystem(this.GetGameInstance()).DelayCallback(tick, 2.0, false);
  }

  public final func OnTick(generation: Int32) -> Void {
    if generation != this.m_generation {
      return;
    };
    if this.ResolvePlayer() {
      this.Recalculate(false);
    };
    this.ScheduleTick();
  }

  // ---- bonus calculation -----------------------------------------------

  // Attunement bonus for one implant: attunement% x the implant's own attunement attribute.
  public final func AttunementBonus(itemData: wref<gameItemData>, out attribute: gamedataStatType, out attrValue: Float) -> Float {
    let player: ref<GameObject> = this.m_player;
    attrValue = 0.0;
    attribute = gamedataStatType.Invalid;
    if !IsDefined(itemData) {
      return 0.0;
    };
    if !IsDefined(player) {
      player = GameInstance.GetPlayerSystem(this.GetGameInstance()).GetLocalPlayerMainGameObject();
    };
    attribute = RedGoldData.GetAttunementAttribute(TweakDBInterface.GetItemRecord(ItemID.GetTDBID(itemData.GetID())));
    if NotEquals(attribute, gamedataStatType.Invalid) && IsDefined(player) {
      attrValue = RedGoldData.GetPlayerStat(player, attribute);
    };
    return this.m_attunementPercent / 100.0 * attrValue;
  }

  // Total multiplier on the vanilla value of one shard stat (1.0 = vanilla).
  public final func StatMultiplier(itemData: wref<gameItemData>, isRandom: Bool, stat: gamedataStatType, attunement: Float) -> Float {
    let m: Float;
    if !this.m_enabled {
      return 1.0;
    };
    if isRandom {
      m = RedGoldCalibration.RandomFactor(stat) * this.m_rollMultiplier;
    } else {
      m = RedGoldCalibration.FactoryFactor(stat) * this.m_factoryStrength / 100.0;
    };
    // Never below vanilla: RedGold only ever strengthens a bonus.
    return MaxF(1.0, m * RedGoldCalibration.TierStep(itemData) * (1.0 + attunement));
  }

  // Modded value of one stat of an implant (used by tooltips and upgrade choices). Returns false if the implant has no such shard stat.
  public final func ModdedShardValue(itemData: wref<gameItemData>, stat: gamedataStatType, out vanilla: Float, out modded: Float) -> Bool {
    let shard: InnerItemData;
    let attribute: gamedataStatType;
    let attrValue: Float;
    let isRandom: Bool;
    if !this.m_enabled || !IsDefined(itemData) || !RedGoldData.GetShard(itemData, shard) {
      return false;
    };
    vanilla = RedGoldData.GetShardStatValue(shard, stat);
    if AbsF(vanilla) < 0.00001 {
      return false;
    };
    isRandom = RedGoldData.IsRandomShard(ItemID.GetTDBID(InnerItemData.GetItemID(shard)));
    modded = vanilla * this.StatMultiplier(itemData, isRandom, stat, this.AttunementBonus(itemData, attribute, attrValue));
    return true;
  }

  // Current amount RedGold has applied to a player stat.
  private final func AppliedAmount(stat: gamedataStatType) -> Float {
    let idx: Int32 = ArrayFindFirst(this.m_appliedStats, stat);
    if idx < 0 {
      return 0.0;
    };
    return this.m_appliedValues[idx];
  }

  public final func Recalculate(verbose: Bool) -> Void {
    let wantStats: array<gamedataStatType>;
    let wantValues: array<Float>;
    let seenShards: array<ItemID>;
    let eqData: ref<EquipmentSystemPlayerData>;
    let areas: array<gamedataEquipmentArea>;
    let stats: array<gamedataStatType>;
    let transactions: ref<TransactionSystem>;
    let itemID: ItemID;
    let itemData: wref<gameItemData>;
    let shard: InnerItemData;
    let shardID: ItemID;
    let attunement: Float;
    let attribute: gamedataStatType;
    let attrValue: Float;
    let isRandom: Bool;
    let mult: Float;
    let playerStat: gamedataStatType;
    let vanillaStats: array<gamedataStatType>;
    let vanillaSums: array<Float>;
    let baseline: Float;
    let value: Float;
    let duplicate: Bool;
    let implants: Int32 = 0;
    let shards: Int32 = 0;
    let a: Int32;
    let s: Int32;
    let k: Int32;
    let d: Int32;
    let idx: Int32;
    if !IsDefined(this.m_player) && !this.ResolvePlayer() {
      if verbose { this.Log("recalc skipped: no player yet (load a save)"); };
      return;
    };
    if this.m_enabled {
      eqData = EquipmentSystem.GetData(this.m_player);
      transactions = GameInstance.GetTransactionSystem(this.m_player.GetGame());
      stats = RedGoldData.ShardStats();
      if IsDefined(eqData) {
        areas = eqData.GetAllCyberwareEquipmentAreas();
        a = 0;
        while a < ArraySize(areas) {
          s = 0;
          while s < eqData.GetNumberOfSlots(areas[a]) {
            itemID = eqData.GetItemInEquipSlot(areas[a], s);
            if ItemID.IsValid(itemID) {
              implants += 1;
              itemData = transactions.GetItemData(this.m_player, itemID);
              if RedGoldData.GetShard(itemData, shard) {
                shardID = InnerItemData.GetItemID(shard);
                duplicate = false;
                d = 0;
                while d < ArraySize(seenShards) {
                  if RPGManager.IsItemEffectivelyIdentical(seenShards[d], shardID) {
                    duplicate = true;
                  };
                  d += 1;
                };
                if !duplicate {
                  shards += 1;
                  ArrayPush(seenShards, shardID);
                  isRandom = RedGoldData.IsRandomShard(ItemID.GetTDBID(shardID));
                  attunement = this.AttunementBonus(itemData, attribute, attrValue);
                  if verbose {
                    this.Log(TDBID.ToStringDEBUG(ItemID.GetTDBID(itemID)) + ": " + (isRandom ? "random" : "factory") + " shard, tier step "
                      + FloatToString(RedGoldCalibration.TierStep(itemData)) + ", attuned to " + RedGoldData.StatName(attribute)
                      + " (" + FloatToString(attrValue) + ") +" + FloatToString(attunement * 100.0) + "%");
                  };
                  k = 0;
                  while k < ArraySize(stats) {
                    value = RedGoldData.GetShardStatValue(shard, stats[k]);
                    if AbsF(value) > 0.0001 {
                      mult = this.StatMultiplier(itemData, isRandom, stats[k], attunement);
                      if verbose {
                        this.Log("    " + RedGoldData.StatName(stats[k]) + " vanilla " + FloatToString(value) + " x" + FloatToString(mult) + " = " + FloatToString(value * mult));
                      };
                      playerStat = RedGoldData.PlayerStatFor(stats[k]);
                      idx = ArrayFindFirst(wantStats, playerStat);
                      if idx < 0 {
                        ArrayPush(wantStats, playerStat);
                        ArrayPush(wantValues, value * (mult - 1.0));
                        ArrayPush(vanillaStats, playerStat);
                        ArrayPush(vanillaSums, value);
                      } else {
                        wantValues[idx] += value * (mult - 1.0);
                        vanillaSums[idx] += value;
                      };
                    };
                    k += 1;
                  };
                };
              };
            };
            s += 1;
          };
          a += 1;
        };
      };
    };
    // Stat routing: some shard stats (e.g. StealthHitDamageBonus) never reach the player in vanilla.
    // If the player's value without RedGold is far below what the shards hold, RedGold applies the full value.
    if this.m_enabled && ArraySize(wantStats) > 0 {
      k = 0;
      while k < ArraySize(wantStats) {
        baseline = GameInstance.GetStatsSystem(this.m_player.GetGame()).GetStatValue(Cast<StatsObjectID>(this.m_player.GetEntityID()), wantStats[k]) - this.AppliedAmount(wantStats[k]);
        if vanillaSums[k] > 0.0001 && baseline < vanillaSums[k] * 0.5 {
          wantValues[k] += vanillaSums[k];
          if verbose {
            this.Log("routing: " + RedGoldData.StatName(wantStats[k]) + " from implants (" + FloatToString(vanillaSums[k]) + ") does not reach the player (" + FloatToString(baseline) + "), RedGold applies the full value");
          };
        };
        k += 1;
      };
    };
    if verbose {
      this.Log("scan: " + IntToString(implants) + " implants, " + IntToString(shards) + " stats shards, " + IntToString(ArraySize(wantStats)) + " player stats to boost");
    };
    if this.SameAsApplied(wantStats, wantValues) {
      return;
    };
    this.RemoveApplied();
    this.AddAll(wantStats, wantValues);
  }

  private final func SameAsApplied(stats: array<gamedataStatType>, values: array<Float>) -> Bool {
    let i: Int32 = 0;
    if ArraySize(stats) != ArraySize(this.m_appliedStats) {
      return false;
    };
    while i < ArraySize(stats) {
      if NotEquals(stats[i], this.m_appliedStats[i]) || AbsF(values[i] - this.m_appliedValues[i]) > 0.0005 {
        return false;
      };
      i += 1;
    };
    return true;
  }

  private final func AddAll(stats: array<gamedataStatType>, values: array<Float>) -> Void {
    let statsSystem: ref<StatsSystem> = GameInstance.GetStatsSystem(this.m_player.GetGame());
    let playerID: StatsObjectID = Cast<StatsObjectID>(this.m_player.GetEntityID());
    let mod: ref<gameStatModifierData>;
    let before: Float;
    let after: Float;
    let ok: Bool;
    let i: Int32 = 0;
    while i < ArraySize(stats) {
      before = statsSystem.GetStatValue(playerID, stats[i]);
      mod = RPGManager.CreateStatModifier(stats[i], gameStatModifierType.Additive, values[i]);
      ok = statsSystem.AddModifier(playerID, mod);
      after = statsSystem.GetStatValue(playerID, stats[i]);
      this.Log("APPLY player " + RedGoldData.StatName(stats[i]) + " +" + FloatToString(values[i]) + " (" + FloatToString(before) + " -> " + FloatToString(after) + ", ok=" + BoolToString(ok) + ")");
      ArrayPush(this.m_appliedStats, stats[i]);
      ArrayPush(this.m_appliedValues, values[i]);
      ArrayPush(this.m_appliedMods, mod);
      i += 1;
    };
  }

  private final func RemoveApplied() -> Void {
    let statsSystem: ref<StatsSystem>;
    let playerID: StatsObjectID;
    let i: Int32 = 0;
    if IsDefined(this.m_player) && ArraySize(this.m_appliedMods) > 0 {
      statsSystem = GameInstance.GetStatsSystem(this.m_player.GetGame());
      playerID = Cast<StatsObjectID>(this.m_player.GetEntityID());
      while i < ArraySize(this.m_appliedMods) {
        statsSystem.RemoveModifier(playerID, this.m_appliedMods[i]);
        i += 1;
      };
      this.Log("removed " + IntToString(ArraySize(this.m_appliedMods)) + " previous RedGold modifiers");
    };
    this.ForgetApplied();
  }

  private final func ForgetApplied() -> Void {
    ArrayClear(this.m_appliedStats);
    ArrayClear(this.m_appliedValues);
    ArrayClear(this.m_appliedMods);
  }
}

@wrapMethod(PlayerPuppet)
protected cb func OnGameAttached() -> Bool {
  let result: Bool = wrappedMethod();
  let system: ref<RedGoldSystem>;
  system = RedGoldSystem.Get(this.GetGame());
  if IsDefined(system) {
    system.Log("PlayerPuppet attached");
    system.OnPlayerAttached();
  };
  return result;
}

@wrapMethod(PlayerPuppet)
protected cb func OnDetach() -> Bool {
  let system: ref<RedGoldSystem> = RedGoldSystem.Get(this.GetGame());
  if IsDefined(system) {
    system.Stop();
  };
  return wrappedMethod();
}
