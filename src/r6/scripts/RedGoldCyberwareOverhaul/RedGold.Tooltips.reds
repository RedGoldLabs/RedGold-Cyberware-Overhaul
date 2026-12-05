// RedGold Cyberware Overhaul - tooltips show the real (modded) values.
// Every item tooltip stat line, including the ripperdoc upgrade choices, is read through
// UIInventoryItemStatsManager.InternalFetchStatByType. For cyberware bonus stats RedGold
// replaces the vanilla shard part of the value with the modded value it actually applies.

@wrapMethod(UIInventoryItemStatsManager)
private final func InternalFetchStatByType(statType: gamedataStatType, statId: TweakDBID, skipEmpty: Bool) -> ref<UIInventoryItemStat> {
  let stat: ref<UIInventoryItemStat> = wrappedMethod(statType, statId, skipEmpty);
  let system: ref<RedGoldSystem>;
  let itemData: ref<gameItemData>;
  let shardStat: gamedataStatType = statType;
  let vanilla: Float;
  let modded: Float;
  let shardStats: array<gamedataStatType>;
  if !IsDefined(stat) {
    return stat;
  };
  itemData = this.m_gameItemData;
  if !IsDefined(itemData) {
    return stat;
  };
  if Equals(shardStat, gamedataStatType.Armor) {
    shardStat = gamedataStatType.ItemArmor;
  };
  shardStats = RedGoldData.ShardStats();
  if !ArrayContains(shardStats, shardStat) {
    return stat;
  };
  system = RedGoldSystem.Get(GetGameInstance());
  if IsDefined(system) && system.ModdedShardValue(itemData, shardStat, vanilla, modded) {
    stat.Value += modded - vanilla;
    system.Log("tooltip: " + TDBID.ToStringDEBUG(ItemID.GetTDBID(itemData.GetID())) + " " + RedGoldData.StatName(statType)
      + " " + FloatToString(vanilla) + " -> " + FloatToString(modded));
  };
  return stat;
}
