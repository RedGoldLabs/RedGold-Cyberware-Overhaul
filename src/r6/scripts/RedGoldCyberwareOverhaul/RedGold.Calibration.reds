// RedGold Cyberware Overhaul - v1.1 value calibration.
//
// final = vanilla x category factor x tier step x (random shards: roll multiplier / factory shards: strength) x (1 + attunement)
//
// Every bonus stat has a "base unit" b: the vanilla factory value before quality scaling, which is also
// the minimum of its random roll (random rolls go from b to 5b). Vanilla factory shards are b x 2.86 at
// Legendary. Category targets below are the Legendary (T5, no "+") value before attunement:
//   factory factor = target / (b x 2.86)
//   random factor  = target / (b x 4 x 3)     -> a good roll (4b) at the default x3 lands on the target
//   utility stats: factory x3, random x1 (x3 at the default roll multiplier)
// Tier step: Common 0.5, Uncommon 0.65, Rare 0.8, Epic 0.9, Legendary 1.0, +0.05 per "+".

public abstract class RedGoldCalibration {

  public final static func CatUtility() -> Int32 { return 0; }

  // Category of a stat: 0 utility, 1 health, 2 armor, 3 crit chance, 4 crit damage, 5 damage %, 6 chance/percent-point bonuses.
  public final static func Category(stat: gamedataStatType) -> Int32 {
    switch stat {
      case gamedataStatType.Health:
        return 1;
      case gamedataStatType.ItemArmor:
      case gamedataStatType.Armor:
        return 2;
      case gamedataStatType.CritChanceBonus:
        return 3;
      case gamedataStatType.CritDamageBonus:
        return 4;
      case gamedataStatType.MeleeDamagePercentBonus:
      case gamedataStatType.BonusQuickHackDamage:
      case gamedataStatType.ExplosionDamagePercentBonus:
      case gamedataStatType.ChemicalDamagePercentBonus:
      case gamedataStatType.ElectricDamagePercentBonus:
      case gamedataStatType.ThermalDamagePercentBonus:
      case gamedataStatType.DamageOverTimePercentBonus:
      case gamedataStatType.HeadshotDamageMultiplier:
      case gamedataStatType.BonusPercentDamageToEnemiesAtFullHealth:
      case gamedataStatType.BonusPercentDamageToEnemiesBelowHalfHealth:
      case gamedataStatType.BonusPercentDamageVsBurningEnemies:
        return 5;
      case gamedataStatType.BonusRicochetDamage:
      case gamedataStatType.BonusCritChanceVsElectrocutedEnemies:
      case gamedataStatType.MitigationChance:
      case gamedataStatType.MitigationStrength:
        return 6;
    };
    return 0;
  }

  // Legendary (T5) target before attunement, in the stat's own units.
  public final static func Target(category: Int32) -> Float {
    switch category {
      case 1: return 23.0;   // Health: T4 ~19, T5 23, T5++ ~25
      case 2: return 16.0;   // Armor: T4 ~13, T5 16, T5++ ~18
      case 3: return 3.3;    // Crit chance (percent points): T4 ~2.7, T5++ ~3.6
      case 4: return 9.5;    // Crit damage (percent points): T4 ~7.9, T5++ ~10.5
      case 5: return 0.08;   // Damage % (fraction): T4 ~6.6%, T5++ ~8.8%
      case 6: return 4.8;    // Ricochet / mitigation / conditional crit (percent points): T4 ~4, T5++ ~5.3
    };
    return 0.0;
  }

  // Vanilla base unit b (factory value before quality scaling = minimum random roll).
  public final static func BaseUnit(stat: gamedataStatType) -> Float {
    switch stat {
      case gamedataStatType.Health: return 1.0;
      case gamedataStatType.ItemArmor: return 1.5;
      case gamedataStatType.Armor: return 1.5;
      case gamedataStatType.CritChanceBonus: return 0.2;
      case gamedataStatType.CritDamageBonus: return 0.5;
      case gamedataStatType.BonusQuickHackDamage: return 0.008;
      case gamedataStatType.BonusRicochetDamage: return 0.5;
      case gamedataStatType.BonusCritChanceVsElectrocutedEnemies: return 1.0;
      case gamedataStatType.MitigationChance: return 0.2;
      case gamedataStatType.MitigationStrength: return 0.2;
    };
    return 0.01; // every damage-% stat
  }

  public final static func FactoryFactor(stat: gamedataStatType) -> Float {
    let cat: Int32 = RedGoldCalibration.Category(stat);
    if cat == 0 {
      return 3.0;
    };
    return RedGoldCalibration.Target(cat) / (RedGoldCalibration.BaseUnit(stat) * 2.86);
  }

  public final static func RandomFactor(stat: gamedataStatType) -> Float {
    let cat: Int32 = RedGoldCalibration.Category(stat);
    if cat == 0 {
      return 1.0;
    };
    return RedGoldCalibration.Target(cat) / (RedGoldCalibration.BaseUnit(stat) * 12.0);
  }

  // Quality stat: 0 Common .. 4 Legendary; IsItemPlus: 0, 1 or 2.
  public final static func TierStep(itemData: wref<gameItemData>) -> Float {
    let tier: Int32;
    let plus: Float;
    let step: Float;
    if !IsDefined(itemData) {
      return 1.0;
    };
    tier = Clamp(RoundF(itemData.GetStatValueByType(gamedataStatType.Quality)), 0, 4);
    plus = ClampF(itemData.GetStatValueByType(gamedataStatType.IsItemPlus), 0.0, 2.0);
    switch tier {
      case 0: step = 0.5; break;
      case 1: step = 0.65; break;
      case 2: step = 0.8; break;
      case 3: step = 0.9; break;
      default: step = 1.0;
    };
    return step + 0.05 * plus;
  }
}
