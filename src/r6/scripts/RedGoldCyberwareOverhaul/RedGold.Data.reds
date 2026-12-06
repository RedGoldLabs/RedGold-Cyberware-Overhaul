// RedGold Cyberware Overhaul - data helpers
// Built for Cyberpunk 2077 patch 2.5 (3.0.88.46235) and redscript 0.5.32.

public abstract class RedGoldData {

  public final static func StatsShardSlot() -> TweakDBID {
    return t"AttachmentSlots.StatsShardSlot";
  }

  // The 36 real stats a cyberware stats shard can grant
  // (vanilla ModifierGroups.TransferCyberwareModifiersToItem).
  public final static func ShardStats() -> array<gamedataStatType> {
    let s: array<gamedataStatType>;
    ArrayPush(s, gamedataStatType.Health);
    ArrayPush(s, gamedataStatType.ItemArmor);
    ArrayPush(s, gamedataStatType.CarryCapacity);
    ArrayPush(s, gamedataStatType.MeleeResistance);
    ArrayPush(s, gamedataStatType.StealthHitDamageBonus);
    ArrayPush(s, gamedataStatType.MeleeDamagePercentBonus);
    ArrayPush(s, gamedataStatType.HealthGeneralRegenRateMult);
    ArrayPush(s, gamedataStatType.HealingItemsEffectPercentBonus);
    ArrayPush(s, gamedataStatType.ReloadSpeedPercentBonus);
    ArrayPush(s, gamedataStatType.ExplosionResistance);
    ArrayPush(s, gamedataStatType.BonusQuickHackDamage);
    ArrayPush(s, gamedataStatType.MitigationChance);
    ArrayPush(s, gamedataStatType.MitigationStrength);
    ArrayPush(s, gamedataStatType.HealingItemsChargesRegenMult);
    ArrayPush(s, gamedataStatType.ExplosionDamagePercentBonus);
    ArrayPush(s, gamedataStatType.RecoilPercentBonus);
    ArrayPush(s, gamedataStatType.DamageOverTimeResistance);
    ArrayPush(s, gamedataStatType.HeadshotDamageMultiplier);
    ArrayPush(s, gamedataStatType.RamOnKill);
    ArrayPush(s, gamedataStatType.BonusRicochetDamage);
    ArrayPush(s, gamedataStatType.GrenadesChargesRegenMult);
    ArrayPush(s, gamedataStatType.ADSSpeedPercentBonus);
    ArrayPush(s, gamedataStatType.VisibilityReduction);
    ArrayPush(s, gamedataStatType.DamageOverTimePercentBonus);
    ArrayPush(s, gamedataStatType.CritChanceBonus);
    ArrayPush(s, gamedataStatType.CritDamageBonus);
    ArrayPush(s, gamedataStatType.BonusPercentDamageToEnemiesBelowHalfHealth);
    ArrayPush(s, gamedataStatType.BonusPercentDamageToEnemiesAtFullHealth);
    ArrayPush(s, gamedataStatType.PercentDamageReductionFromPoisonedEnemies);
    ArrayPush(s, gamedataStatType.DodgeStaminaCostReduction);
    ArrayPush(s, gamedataStatType.ChemicalDamagePercentBonus);
    ArrayPush(s, gamedataStatType.ThermalDamagePercentBonus);
    ArrayPush(s, gamedataStatType.ElectricDamagePercentBonus);
    ArrayPush(s, gamedataStatType.HealOnKillingBleedingTarget);
    ArrayPush(s, gamedataStatType.BonusCritChanceVsElectrocutedEnemies);
    ArrayPush(s, gamedataStatType.BonusPercentDamageVsBurningEnemies);
    return s;
  }

  public final static func StatName(stat: gamedataStatType) -> String {
    if Equals(stat, gamedataStatType.Invalid) {
      return "none";
    };
    return EnumValueToString("gamedataStatType", Cast<Int64>(EnumInt(stat)));
  }

  // Which player stat receives a shard stat. Item armor only becomes Armor on the item itself,
  // so on the player it has to go to Armor directly.
  public final static func PlayerStatFor(shardStat: gamedataStatType) -> gamedataStatType {
    if Equals(shardStat, gamedataStatType.ItemArmor) {
      return gamedataStatType.Armor;
    };
    return shardStat;
  }

  // A shard's value for one stat. Reads the real stat; falls back to its "<Stat>ModifierHelper"
  // (the value the shard rolled before it is transferred), in case the real stat lives elsewhere.
  public final static func GetShardStatValue(shard: InnerItemData, stat: gamedataStatType) -> Float {
    let value: Float = InnerItemData.GetStatValueByType(shard, stat);
    let helper: gamedataStatType;
    if AbsF(value) > 0.0001 {
      return value;
    };
    helper = IntEnum<gamedataStatType>(Cast<Int32>(EnumValueFromString("gamedataStatType", RedGoldData.StatName(stat) + "ModifierHelper")));
    if EnumInt(helper) <= 0 {
      return 0.0;
    };
    return InnerItemData.GetStatValueByType(shard, helper);
  }

  // Generic tiered shards roll from the random pools; every other shard is a fixed per-implant shard.
  public final static func IsRandomShard(id: TweakDBID) -> Bool {
    return id == t"Items.CyberwareStatsShard"
      || id == t"Items.CyberwareStatsShardCommon"
      || id == t"Items.CyberwareStatsShardUncommon"
      || id == t"Items.CyberwareStatsShardRare"
      || id == t"Items.CyberwareStatsShardEpic"
      || id == t"Items.CyberwareStatsShardLegendary";
  }

  // Same tier mapping as vanilla RPGManager.GetCyberwareUpgradeData.
  public final static func RandomShardForQuality(qualityValue: Int32) -> TweakDBID {
    if qualityValue >= 8 { return t"Items.CyberwareStatsShardLegendary"; };
    if qualityValue >= 6 { return t"Items.CyberwareStatsShardEpic"; };
    if qualityValue >= 4 { return t"Items.CyberwareStatsShardRare"; };
    if qualityValue >= 2 { return t"Items.CyberwareStatsShardUncommon"; };
    return t"Items.CyberwareStatsShardCommon";
  }

  public final static func GetShard(itemData: wref<gameItemData>, out shard: InnerItemData) -> Bool {
    if !IsDefined(itemData) || !itemData.HasPartInSlot(RedGoldData.StatsShardSlot()) {
      return false;
    };
    itemData.GetItemPart(shard, RedGoldData.StatsShardSlot());
    return true;
  }

  public final static func HasFixedShard(itemData: wref<gameItemData>) -> Bool {
    let shard: InnerItemData;
    if !RedGoldData.GetShard(itemData, shard) {
      return false;
    };
    return !RedGoldData.IsRandomShard(ItemID.GetTDBID(InnerItemData.GetItemID(shard)));
  }

  // Every non-zero bonus stat of an implant's stats shard, in ShardStats() order.
  public final static func ShardSignature(itemData: wref<gameItemData>, out stats: array<gamedataStatType>, out values: array<Float>) -> Bool {
    let shard: InnerItemData;
    let all: array<gamedataStatType>;
    let v: Float;
    let i: Int32;
    ArrayClear(stats);
    ArrayClear(values);
    if !RedGoldData.GetShard(itemData, shard) {
      return false;
    };
    all = RedGoldData.ShardStats();
    i = 0;
    while i < ArraySize(all) {
      v = RedGoldData.GetShardStatValue(shard, all[i]);
      if AbsF(v) > 0.0001 {
        ArrayPush(stats, all[i]);
        ArrayPush(values, v);
      };
      i += 1;
    };
    return ArraySize(stats) > 0;
  }

  public final static func SameStats(a: array<gamedataStatType>, b: array<gamedataStatType>) -> Bool {
    let i: Int32 = 0;
    if ArraySize(a) != ArraySize(b) {
      return false;
    };
    while i < ArraySize(a) {
      if NotEquals(a[i], b[i]) {
        return false;
      };
      i += 1;
    };
    return true;
  }

  public final static func SignatureText(stats: array<gamedataStatType>, values: array<Float>) -> String {
    let text: String = "";
    let i: Int32 = 0;
    while i < ArraySize(stats) {
      if i > 0 {
        text += ", ";
      };
      text += RedGoldData.StatName(stats[i]) + " " + FloatToString(values[i]);
      i += 1;
    };
    return text;
  }

  // First shard stat with a non-zero value, in ShardStats() order.
  public final static func GetPrimaryStat(itemData: wref<gameItemData>, out stat: gamedataStatType, out value: Float) -> Bool {
    let shard: InnerItemData;
    let stats: array<gamedataStatType>;
    let v: Float;
    let i: Int32;
    if !RedGoldData.GetShard(itemData, shard) {
      return false;
    };
    stats = RedGoldData.ShardStats();
    i = 0;
    while i < ArraySize(stats) {
      v = RedGoldData.GetShardStatValue(shard, stats[i]);
      if AbsF(v) > 0.0001 {
        stat = stats[i];
        value = v;
        return true;
      };
      i += 1;
    };
    return false;
  }

  // The attribute an implant is attuned to (Strength = Body), read from its AttunementHelper modifier.
  public final static func GetAttunementAttribute(record: wref<Item_Record>) -> gamedataStatType {
    let mods: array<wref<StatModifier_Record>>;
    let combined: wref<CombinedStatModifier_Record>;
    let i: Int32;
    if !IsDefined(record) {
      return gamedataStatType.Invalid;
    };
    record.StatModifiers(mods);
    i = 0;
    while i < ArraySize(mods) {
      if IsDefined(mods[i]) && StrBeginsWith(mods[i].StatType().EnumName(), "AttunementHelper") {
        combined = mods[i] as CombinedStatModifier_Record;
        if IsDefined(combined) && IsDefined(combined.RefStat()) {
          return IntEnum<gamedataStatType>(Cast<Int32>(EnumValueFromString("gamedataStatType", combined.RefStat().EnumName())));
        };
      };
      i += 1;
    };
    return gamedataStatType.Invalid;
  }

  public final static func GetPlayerStat(player: ref<GameObject>, stat: gamedataStatType) -> Float {
    if !IsDefined(player) || Equals(stat, gamedataStatType.Invalid) {
      return 0.0;
    };
    return GameInstance.GetStatsSystem(player.GetGame()).GetStatValue(Cast<StatsObjectID>(player.GetEntityID()), stat);
  }

  public final static func Attributes() -> array<gamedataStatType> {
    let a: array<gamedataStatType>;
    ArrayPush(a, gamedataStatType.Strength);
    ArrayPush(a, gamedataStatType.Reflexes);
    ArrayPush(a, gamedataStatType.TechnicalAbility);
    ArrayPush(a, gamedataStatType.Intelligence);
    ArrayPush(a, gamedataStatType.Cool);
    return a;
  }

  // Player's highest and second-highest attributes.
  public final static func TopAttributes(player: ref<GameObject>, out first: gamedataStatType, out second: gamedataStatType) -> Void {
    let attrs: array<gamedataStatType> = RedGoldData.Attributes();
    let best: Float = -1.0;
    let next: Float = -1.0;
    let v: Float;
    let i: Int32 = 0;
    first = gamedataStatType.Invalid;
    second = gamedataStatType.Invalid;
    while i < ArraySize(attrs) {
      v = RedGoldData.GetPlayerStat(player, attrs[i]);
      if v > best {
        next = best;
        second = first;
        best = v;
        first = attrs[i];
      } else {
        if v > next {
          next = v;
          second = attrs[i];
        };
      };
      i += 1;
    };
  }

  // Shard stats that suit each attribute's playstyle (used by build weighting).
  public final static func IsPreferredStat(attribute: gamedataStatType, stat: gamedataStatType) -> Bool {
    switch attribute {
      case gamedataStatType.Strength:
        return Equals(stat, gamedataStatType.Health) || Equals(stat, gamedataStatType.ItemArmor)
          || Equals(stat, gamedataStatType.MeleeResistance) || Equals(stat, gamedataStatType.MeleeDamagePercentBonus)
          || Equals(stat, gamedataStatType.MitigationChance) || Equals(stat, gamedataStatType.MitigationStrength)
          || Equals(stat, gamedataStatType.HealthGeneralRegenRateMult) || Equals(stat, gamedataStatType.CarryCapacity)
          || Equals(stat, gamedataStatType.DamageOverTimeResistance) || Equals(stat, gamedataStatType.ExplosionResistance);
      case gamedataStatType.Reflexes:
        return Equals(stat, gamedataStatType.CritChanceBonus) || Equals(stat, gamedataStatType.CritDamageBonus)
          || Equals(stat, gamedataStatType.ADSSpeedPercentBonus) || Equals(stat, gamedataStatType.ReloadSpeedPercentBonus)
          || Equals(stat, gamedataStatType.RecoilPercentBonus) || Equals(stat, gamedataStatType.DodgeStaminaCostReduction)
          || Equals(stat, gamedataStatType.HeadshotDamageMultiplier) || Equals(stat, gamedataStatType.BonusPercentDamageToEnemiesBelowHalfHealth);
      case gamedataStatType.TechnicalAbility:
        return Equals(stat, gamedataStatType.BonusRicochetDamage) || Equals(stat, gamedataStatType.ExplosionDamagePercentBonus)
          || Equals(stat, gamedataStatType.GrenadesChargesRegenMult) || Equals(stat, gamedataStatType.HealingItemsChargesRegenMult)
          || Equals(stat, gamedataStatType.HealingItemsEffectPercentBonus) || Equals(stat, gamedataStatType.ElectricDamagePercentBonus)
          || Equals(stat, gamedataStatType.ThermalDamagePercentBonus) || Equals(stat, gamedataStatType.ItemArmor);
      case gamedataStatType.Intelligence:
        return Equals(stat, gamedataStatType.BonusQuickHackDamage) || Equals(stat, gamedataStatType.RamOnKill)
          || Equals(stat, gamedataStatType.DamageOverTimePercentBonus) || Equals(stat, gamedataStatType.ChemicalDamagePercentBonus)
          || Equals(stat, gamedataStatType.ElectricDamagePercentBonus) || Equals(stat, gamedataStatType.BonusCritChanceVsElectrocutedEnemies)
          || Equals(stat, gamedataStatType.BonusPercentDamageVsBurningEnemies);
      case gamedataStatType.Cool:
        return Equals(stat, gamedataStatType.StealthHitDamageBonus) || Equals(stat, gamedataStatType.HeadshotDamageMultiplier)
          || Equals(stat, gamedataStatType.VisibilityReduction) || Equals(stat, gamedataStatType.CritDamageBonus)
          || Equals(stat, gamedataStatType.PercentDamageReductionFromPoisonedEnemies) || Equals(stat, gamedataStatType.ChemicalDamagePercentBonus)
          || Equals(stat, gamedataStatType.BonusPercentDamageToEnemiesAtFullHealth) || Equals(stat, gamedataStatType.HealOnKillingBleedingTarget);
      default:
        return false;
    };
  }

  // 5000 -> "5,000"
  public final static func FormatThousands(value: Int32) -> String {
    let digits: String = IntToString(value);
    let result: String = "";
    let count: Int32 = 0;
    let i: Int32 = StrLen(digits) - 1;
    while i >= 0 {
      if count > 0 && count % 3 == 0 {
        result = "," + result;
      };
      result = StrMid(digits, i, 1) + result;
      count += 1;
      i -= 1;
    };
    return result;
  }
}
