// RedGold Cyberware Overhaul - ripperdoc upgrade hooks
//  #3 build weighting   : options 2/3 favour stats that fit your two highest attributes
//  #5 fresh rolls       : the roll seed advances every time the upgrade screen opens
//  #5 paid reroll       : a button in the upgrade popup re-rolls the choices for eddies
//  #6 rolls keep growing: option 1 may be a stronger copy of the SAME roll (same stats, never lower, same on every reroll)
//  #4 (partial)         : implants with a fixed stats shard may switch to a random stat
//
// All choices are still the game's own stats-shard items in AttachmentSlots.StatsShardSlot,
// so the 2.5 Glamdoc customization (which copies that shard) keeps working.

public abstract class RedGoldUpgrade {

  // How many alternative seeds we try per option (each try builds one temporary item).
  public final static func GrowthBudget() -> Int32 { return 36; }
  public final static func WeightBudget() -> Int32 { return 18; }

  // Builds one upgrade option the same way vanilla does, with the given stats shard.
  public final static func BuildOption(owner: ref<GameObject>, upgradeRecord: ref<Item_Record>, shardID: ItemID, useSide: Bool, inventorySystem: wref<UIInventoryScriptableSystem>, out main: ref<gameItemData>, out side: ref<gameItemData>, out inventoryItem: ref<UIInventoryItem>) -> Void {
    let params: ItemModParams;
    let sideParams: ItemModParams;
    params.itemID = ItemID.FromTDBID(upgradeRecord.GetID());
    params.quantity = 1;
    ArrayPush(params.customPartsToInstall, shardID);
    main = Inventory.CreateItemData(params, owner);
    side = null;
    if useSide {
      sideParams.itemID = ItemID.FromTDBID(upgradeRecord.SideUpgradeItemHandle().GetID());
      sideParams.quantity = 1;
      ArrayPush(sideParams.customPartsToInstall, shardID);
      side = Inventory.CreateItemData(sideParams, owner);
    };
    inventoryItem = UIInventoryItem.Make(owner, useSide ? side : main, inventorySystem.GetInventoryItemsManager());
  }

  // #6: option 1 ("keep current roll") may be replaced by a stronger copy of the same roll.
  // Rules (v1.2.2): the candidate must have exactly the same bonus stats as the current shard, and every
  // value must be >= both the current value and vanilla option 1. Candidates are seeded from the current
  // shard itself, not from the upgrade seed, so option 1 is the same on every open and every reroll.
  public final static func GrowKeptStat(owner: ref<GameObject>, data: ref<RipperdocTokenPopupData>, current: wref<gameItemData>, upgradeRecord: ref<Item_Record>, shardRecord: TweakDBID, useSide: Bool, inventorySystem: wref<UIInventoryScriptableSystem>) -> Void {
    let system: ref<RedGoldSystem> = RedGoldSystem.Get(owner.GetGame());
    let currentShard: InnerItemData;
    let keptStats: array<gamedataStatType>;
    let keptValues: array<Float>;
    let baseStats: array<gamedataStatType>;
    let baseValues: array<Float>;
    let candStats: array<gamedataStatType>;
    let candValues: array<Float>;
    let floors: array<Float>;
    let referenceID: ItemID;
    let bestScore: Float = 0.0;
    let score: Float;
    let ok: Bool;
    let bestOffset: Int32 = -1;
    let main: ref<gameItemData>;
    let side: ref<gameItemData>;
    let invItem: ref<UIInventoryItem>;
    let i: Int32;
    let k: Int32;
    if !RedGoldData.GetShard(current, currentShard) || !RedGoldData.ShardSignature(current, keptStats, keptValues) {
      return;
    };
    // Vanilla option 1 is a copy of the current shard (same record, same seed). If it does not match, leave it alone.
    if !RedGoldData.ShardSignature(data.option1GameItemData, baseStats, baseValues) || !RedGoldData.SameStats(keptStats, baseStats) {
      system.Log("  choice 1: vanilla copy (" + RedGoldData.SignatureText(baseStats, baseValues) + ") differs from the current shard ("
        + RedGoldData.SignatureText(keptStats, keptValues) + "), kept as vanilla");
      return;
    };
    k = 0;
    while k < ArraySize(keptStats) {
      ArrayPush(floors, MaxF(AbsF(keptValues[k]), AbsF(baseValues[k])));
      bestScore += AbsF(baseValues[k]) / MaxF(floors[k], 0.0001);
      k += 1;
    };
    referenceID = InnerItemData.GetItemID(currentShard);
    i = 0;
    while i < RedGoldUpgrade.GrowthBudget() {
      RedGoldUpgrade.BuildOption(owner, upgradeRecord, ItemID.DuplicateRandomSeedWithOffset(referenceID, shardRecord, 100 + i), false, inventorySystem, main, side, invItem);
      if RedGoldData.ShardSignature(main, candStats, candValues) && RedGoldData.SameStats(keptStats, candStats) {
        ok = true;
        score = 0.0;
        k = 0;
        while k < ArraySize(candStats) {
          if AbsF(candValues[k]) < floors[k] - 0.00001 {
            ok = false;
          };
          score += AbsF(candValues[k]) / MaxF(floors[k], 0.0001);
          k += 1;
        };
        if ok && score > bestScore + 0.00001 {
          bestScore = score;
          bestOffset = 100 + i;
        };
      };
      i += 1;
    };
    if bestOffset < 0 {
      system.Log("  choice 1: vanilla copy kept (" + RedGoldData.SignatureText(baseStats, baseValues) + ")");
      return;
    };
    RedGoldUpgrade.BuildOption(owner, upgradeRecord, ItemID.DuplicateRandomSeedWithOffset(referenceID, shardRecord, bestOffset), useSide, inventorySystem, main, side, invItem);
    RedGoldData.ShardSignature(main, candStats, candValues);
    system.Log("  choice 1: grown copy (" + RedGoldData.SignatureText(candStats, candValues) + "), was " + RedGoldData.SignatureText(keptStats, keptValues));
    data.option1GameItemData = main;
    data.option1SideItemData = side;
    data.option1InventoryItem = invItem;
  }

  // #3: find a seed whose stat suits `attribute` and is not already offered; returns -1 if none.
  public final static func FindWeightedOffset(owner: ref<GameObject>, upgradeRecord: ref<Item_Record>, shardRecord: TweakDBID, seed: Uint32, attribute: gamedataStatType, avoid: array<gamedataStatType>, firstOffset: Int32, inventorySystem: wref<UIInventoryScriptableSystem>) -> Int32 {
    let main: ref<gameItemData>;
    let side: ref<gameItemData>;
    let invItem: ref<UIInventoryItem>;
    let stat: gamedataStatType;
    let value: Float;
    let i: Int32 = 0;
    if Equals(attribute, gamedataStatType.Invalid) {
      return -1;
    };
    while i < RedGoldUpgrade.WeightBudget() {
      RedGoldUpgrade.BuildOption(owner, upgradeRecord, ItemID.CreateFromSeedWithOffset(shardRecord, seed, firstOffset + i), false, inventorySystem, main, side, invItem);
      if RedGoldData.GetPrimaryStat(main, stat, value) && RedGoldData.IsPreferredStat(attribute, stat) && !ArrayContains(avoid, stat) {
        return firstOffset + i;
      };
      i += 1;
    };
    return -1;
  }

  public final static func WeightOptions(owner: ref<GameObject>, data: ref<RipperdocTokenPopupData>, upgradeRecord: ref<Item_Record>, shardRecord: TweakDBID, seed: Uint32, useSide: Bool, inventorySystem: wref<UIInventoryScriptableSystem>) -> Void {
    let first: gamedataStatType;
    let second: gamedataStatType;
    let avoid: array<gamedataStatType>;
    let stat: gamedataStatType;
    let value: Float;
    let offset: Int32;
    let main: ref<gameItemData>;
    let side: ref<gameItemData>;
    let invItem: ref<UIInventoryItem>;
    RedGoldData.TopAttributes(owner, first, second);
    if RedGoldData.GetPrimaryStat(data.option1GameItemData, stat, value) {
      ArrayPush(avoid, stat);
    };
    if IsDefined(data.option2GameItemData) {
      offset = RedGoldUpgrade.FindWeightedOffset(owner, upgradeRecord, shardRecord, seed, first, avoid, 200, inventorySystem);
      if offset >= 0 {
        RedGoldUpgrade.BuildOption(owner, upgradeRecord, ItemID.CreateFromSeedWithOffset(shardRecord, seed, offset), useSide, inventorySystem, main, side, invItem);
        data.option2GameItemData = main;
        data.option2SideItemData = side;
        data.option2InventoryItem = invItem;
      };
      if RedGoldData.GetPrimaryStat(data.option2GameItemData, stat, value) {
        ArrayPush(avoid, stat);
      };
    };
    if IsDefined(data.option3GameItemData) {
      offset = RedGoldUpgrade.FindWeightedOffset(owner, upgradeRecord, shardRecord, seed, second, avoid, 300, inventorySystem);
      if offset >= 0 {
        RedGoldUpgrade.BuildOption(owner, upgradeRecord, ItemID.CreateFromSeedWithOffset(shardRecord, seed, offset), useSide, inventorySystem, main, side, invItem);
        data.option3GameItemData = main;
        data.option3SideItemData = side;
        data.option3InventoryItem = invItem;
      };
    };
  }
}

// Seed step used by RedGold. Vanilla steps by 3, but RedGold searches a window of ~240 offsets,
// so a small step would keep showing the same candidates. 1000 guarantees a fresh window.
public abstract class RedGoldSeed {
  public final static func Step() -> Uint32 { return 1000u; }

  public final static func Advance(game: GameInstance, reason: String) -> Void {
    let inventory: ref<InventoryManager> = GameInstance.GetInventoryManager(game);
    let before: Uint32 = inventory.GetCyberwareUpgradeSeed();
    let system: ref<RedGoldSystem> = RedGoldSystem.Get(game);
    inventory.IncrementCyberwareUpgradeSeed(RedGoldSeed.Step());
    if IsDefined(system) {
      system.Log(reason + ": roll seed " + ToString(before) + " -> " + ToString(inventory.GetCyberwareUpgradeSeed()));
    };
  }
}

public abstract class RedGoldDescribe {
  public final static func Option(label: String, itemData: wref<gameItemData>) -> String {
    let stat: gamedataStatType;
    let value: Float;
    if !IsDefined(itemData) {
      return label + "=none";
    };
    if RedGoldData.GetPrimaryStat(itemData, stat, value) {
      return label + "=" + RedGoldData.StatName(stat) + " " + FloatToString(value);
    };
    return label + "=(no shard stat)";
  }
}

@wrapMethod(RPGManager)
public final static func GetCyberwareUpgradeData(owner: ref<GameObject>, itemData: wref<UIInventoryItem>, upgradeItemRecord: ref<Item_Record>, costData: CyberwareUpgradeCostData, seed: Uint32, inventorySystem: wref<UIInventoryScriptableSystem>, useMultichoice: Bool) -> ref<RipperdocTokenPopupData> {
  let data: ref<RipperdocTokenPopupData> = wrappedMethod(owner, itemData, upgradeItemRecord, costData, seed, inventorySystem, useMultichoice);
  let system: ref<RedGoldSystem> = RedGoldSystem.Get(owner.GetGame());
  let shardRecord: TweakDBID;
  let currentShard: InnerItemData;
  let useSide: Bool;
  if !IsDefined(system) || !system.IsEnabled() || !IsDefined(data) || !IsDefined(upgradeItemRecord) || !IsDefined(itemData) {
    return data;
  };
  system.Log("upgrade popup for " + TDBID.ToStringDEBUG(upgradeItemRecord.GetID()) + ", seed " + ToString(seed) + ", multichoice=" + BoolToString(useMultichoice));
  system.Log("  vanilla: " + RedGoldDescribe.Option("1", data.option1GameItemData) + " | " + RedGoldDescribe.Option("2", data.option2GameItemData) + " | " + RedGoldDescribe.Option("3", data.option3GameItemData));
  shardRecord = RedGoldData.RandomShardForQuality(upgradeItemRecord.QualityHandle().Value());
  useSide = IsDefined(data.option1SideItemData);
  if system.RollsKeepGrowing() && RedGoldData.GetShard(itemData.GetItemData(), currentShard)
      && RedGoldData.IsRandomShard(ItemID.GetTDBID(InnerItemData.GetItemID(currentShard))) {
    RedGoldUpgrade.GrowKeptStat(owner, data, itemData.GetItemData(), upgradeItemRecord, shardRecord, useSide, inventorySystem);
  };
  if system.BuildWeighting() && useMultichoice {
    RedGoldUpgrade.WeightOptions(owner, data, upgradeItemRecord, shardRecord, seed, useSide, inventorySystem);
  };
  system.Log("  RedGold: " + RedGoldDescribe.Option("1", data.option1GameItemData) + " | " + RedGoldDescribe.Option("2", data.option2GameItemData) + " | " + RedGoldDescribe.Option("3", data.option3GameItemData));
  return data;
}

// #4 (partial): implants that still have their fixed per-implant shard get the choice screen,
// so they can switch to a random stat. Operating systems are excluded, as in vanilla.
@wrapMethod(RPGManager)
public final static func ShouldShowCWChoice(owner: ref<GameObject>, itemData: wref<UIInventoryItem>) -> Bool {
  let system: ref<RedGoldSystem>;
  if wrappedMethod(owner, itemData) {
    return true;
  };
  system = RedGoldSystem.Get(owner.GetGame());
  return IsDefined(system) && system.FixedCanSwitch() && IsDefined(itemData)
    && NotEquals(itemData.GetEquipmentArea(), gamedataEquipmentArea.SystemReplacementCW)
    && RedGoldData.HasFixedShard(itemData.GetItemData());
}

// #5: advance the roll seed every time the upgrade screen opens.
@wrapMethod(RipperDocGameController)
private final func StartCWUpgrade() -> Void {
  let system: ref<RedGoldSystem> = RedGoldSystem.Get(this.m_player.GetGame());
  if IsDefined(system) && system.SeedOnOpen() {
    RedGoldSeed.Advance(this.m_player.GetGame(), "upgrade screen opened");
  };
  wrappedMethod();
}

// #5: paid reroll re-opens the upgrade popup with a new seed.
@wrapMethod(RipperDocGameController)
protected cb func OnBuyShardPopupClosed(data: ref<inkGameNotificationData>) -> Bool {
  let result: Bool = wrappedMethod(data);
  let system: ref<RedGoldSystem> = RedGoldSystem.Get(this.m_player.GetGame());
  if IsDefined(system) && system.ConsumeRerollRequest() {
    system.Log("reroll: reopening upgrade popup");
    if !system.SeedOnOpen() {
      RedGoldSeed.Advance(this.m_player.GetGame(), "paid reroll");
    };
    this.StartCWUpgrade();
  };
  return result;
}

@addField(RipperdocTokenPopup)
private let m_redGoldRerollUsed: Bool;

@addField(RipperdocTokenPopup)
private let m_redGoldRerollButton: wref<inkWidget>;

@addField(RipperdocTokenPopup)
private let m_redGoldHint: wref<LabelInputDisplayController>;

// Rewrites the hint for keyboard or controller ("press R" / "press Y / Triangle").
@addMethod(RipperdocTokenPopup)
public final func RedGoldRefreshHint(usingPad: Bool) -> Void {
  let system: ref<RedGoldSystem> = RedGoldSystem.Get(this.GetPlayerControlledObject().GetGame());
  if IsDefined(system) && IsDefined(this.m_redGoldHint) {
    this.m_redGoldHint.RedGoldSetTextOnly(this.RedGoldRerollLabel(system.RerollCost()) + ": press " + system.RerollKeyText(usingPad));
  };
}

// Keyboard/controller action for the reroll. v1.0.1 used drop_item, which never reaches this popup.
// unequip_item is what the 2.5 Glamdoc screen uses for its own button hint.
@addMethod(RipperdocTokenPopup)
private final func RedGoldRerollAction() -> CName {
  return n"unequip_item";
}

@addMethod(RipperdocTokenPopup)
private final func RedGoldRerollLabel(cost: Int32) -> String {
  if cost <= 0 {
    return "Reroll choices (free)";
  };
  return "Reroll choices (" + RedGoldData.FormatThousands(cost) + " €$)";
}

// Charges the reroll cost and asks the ripperdoc screen to reopen the popup with a new seed.
@addMethod(RipperdocTokenPopup)
public final func RedGoldDoReroll(source: String) -> Void {
  let player: ref<GameObject> = this.GetPlayerControlledObject();
  let system: ref<RedGoldSystem> = RedGoldSystem.Get(player.GetGame());
  let transactions: ref<TransactionSystem>;
  let money: Int32;
  let cost: Int32;
  if !IsDefined(system) || !system.PaidReroll() {
    return;
  };
  system.Log("reroll requested (" + source + ")");
  if this.m_redGoldRerollUsed {
    return;
  };
  transactions = GameInstance.GetTransactionSystem(player.GetGame());
  cost = system.RerollCost();
  money = transactions.GetItemQuantity(player, MarketSystem.Money());
  if money < cost {
    system.Log("reroll refused: " + IntToString(money) + " eddies < cost " + IntToString(cost));
    this.m_audioSystem.Play(n"ui_menu_item_crafting_fail");
    return;
  };
  this.m_redGoldRerollUsed = true;
  if cost > 0 {
    transactions.RemoveItem(player, MarketSystem.Money(), cost);
  };
  system.Log("reroll: charged " + IntToString(cost) + " eddies (had " + IntToString(money) + ")");
  system.RequestReroll();
  this.m_audioSystem.Play(n"ui_menu_item_bought");
  this.m_choice = -1;
  this.m_result = false;
  this.Close();
}

// Debug aid: logs which of a few candidate actions reach this popup, so a working key can be picked.
@addMethod(RipperdocTokenPopup)
private final func RedGoldLogCandidates(evt: ref<inkPointerEvent>, phase: String) -> Void {
  let system: ref<RedGoldSystem> = RedGoldSystem.Get(this.GetPlayerControlledObject().GetGame());
  let names: array<CName>;
  let found: String = "";
  let i: Int32 = 0;
  if !IsDefined(system) || !system.DebugEnabled() {
    return;
  };
  ArrayPush(names, n"unequip_item");
  ArrayPush(names, n"drop_item");
  ArrayPush(names, n"upgrade_perk");
  ArrayPush(names, n"popup_moveUp");
  ArrayPush(names, n"popup_moveDown");
  ArrayPush(names, n"popup_moveLeft");
  ArrayPush(names, n"popup_moveRight");
  ArrayPush(names, n"close_popup");
  ArrayPush(names, n"click");
  ArrayPush(names, n"UI_Apply");
  ArrayPush(names, n"select");
  while i < ArraySize(names) {
    if evt.IsAction(names[i]) {
      found += NameToString(names[i]) + " ";
    };
    i += 1;
  };
  if StrLen(found) > 0 {
    system.Log("popup input (" + phase + "): " + found);
  };
}

// Text-only hint: "Reroll choices (5,000 €$): RedGold hotkey". The reroll itself is the CET hotkey
// "Reroll upgrade choices" (a clickable button was blocked by the option-3 card's hover area).
@addMethod(LabelInputDisplayController)
public final func RedGoldSetTextOnly(text: String) -> Void {
  let label: wref<inkWidget> = inkTextRef.Get(this.m_inputLabel);
  inkTextRef.SetText(this.m_inputLabel, text);
  // Hide everything in the hint except the label (removes the key icon / "[INVALID INPUT]").
  RedGoldHint.HideAllBut(this.GetRootCompoundWidget(), label);
}

public abstract class RedGoldHint {
  public final static func Contains(widget: wref<inkWidget>, target: wref<inkWidget>) -> Bool {
    let compound: wref<inkCompoundWidget>;
    let i: Int32 = 0;
    if widget == target {
      return true;
    };
    compound = widget as inkCompoundWidget;
    if !IsDefined(compound) {
      return false;
    };
    while i < compound.GetNumChildren() {
      if RedGoldHint.Contains(compound.GetWidgetByIndex(i), target) {
        return true;
      };
      i += 1;
    };
    return false;
  }

  public final static func HideAllBut(root: wref<inkCompoundWidget>, keep: wref<inkWidget>) -> Void {
    let child: wref<inkWidget>;
    let i: Int32 = 0;
    if !IsDefined(root) || !IsDefined(keep) {
      return;
    };
    while i < root.GetNumChildren() {
      child = root.GetWidgetByIndex(i);
      if RedGoldHint.Contains(child, keep) {
        if child != keep {
          RedGoldHint.HideAllBut(child as inkCompoundWidget, keep);
        };
      } else {
        child.SetVisible(false);
      };
      i += 1;
    };
  }
}

// Where the reroll hint goes. The Upgrade button moves to the hovered option (1-3) and overlapped the
// hint in the bottom-right hint row, so the hint goes under the current-implant card (option 0) when
// that area is a vertical stack. Otherwise it stays in the hint row, moved to the front.
@addMethod(RipperdocTokenPopup)
private final func RedGoldHintParent(system: ref<RedGoldSystem>, out inHintRow: Bool) -> wref<inkCompoundWidget> {
  let tooltipParent: wref<inkWidget> = inkWidgetRef.Get(this.m_optionTooltipParent[0]);
  let card: wref<inkWidget> = inkWidgetRef.Get(this.m_optionRef[0]);
  let hintRow: wref<inkCompoundWidget> = inkWidgetRef.Get(this.m_buttonHintsRoot) as inkCompoundWidget;
  system.Log("hint placement: current tooltip parent " + (IsDefined(tooltipParent) ? NameToString(tooltipParent.GetClassName()) : "none")
    + ", current card " + (IsDefined(card) ? NameToString(card.GetClassName()) : "none")
    + ", hint row " + (IsDefined(hintRow) ? NameToString(hintRow.GetClassName()) : "none"));
  if IsDefined(tooltipParent as inkVerticalPanel) {
    inHintRow = false;
    return tooltipParent as inkCompoundWidget;
  };
  if IsDefined(card as inkVerticalPanel) {
    inHintRow = false;
    return card as inkCompoundWidget;
  };
  inHintRow = true;
  return hintRow;
}

@wrapMethod(RipperdocTokenPopup)
private final func SetButtonHints() -> Void {
  let system: ref<RedGoldSystem>;
  let parent: wref<inkCompoundWidget>;
  let inHintRow: Bool;
  let widget: wref<inkWidget>;
  let hint: ref<LabelInputDisplayController>;
  let keyText: String;
  wrappedMethod();
  system = RedGoldSystem.Get(this.GetPlayerControlledObject().GetGame());
  if IsDefined(system) && system.PaidReroll() {
    system.SetActivePopup(this);
    parent = this.RedGoldHintParent(system, inHintRow);
    widget = this.SpawnFromExternal(parent, r"base\\gameplay\\gui\\common\\buttons\\base_buttons.inkwidget", n"inputDisplayLabelFlex");
    if IsDefined(widget) {
      this.m_redGoldRerollButton = widget;
      widget.SetInteractive(false);
      if inHintRow {
        parent.ReorderChild(widget, 0);
      };
      hint = widget.GetController() as LabelInputDisplayController;
      this.m_redGoldHint = hint;
      keyText = system.RerollKeyText(system.UsingController());
      if IsDefined(hint) {
        hint.RedGoldSetTextOnly(this.RedGoldRerollLabel(system.RerollCost()) + ": press " + keyText);
      };
    };
    system.Log("reroll hint added to upgrade popup (" + (inHintRow ? "hint row" : "under current implant") + ")");
  };
}

// The current-implant card reuses the ripperdoc screen's item, whose stat lines were cached before the
// popup opened. Rebuild them so the card shows the same modded values as the options.
@addMethod(UIInventoryItem)
public final func RedGoldRefetchStats() -> Void {
  if (this.m_fetchedFlags & 1024) != 0 {
    this.m_fetchedFlags -= 1024;
  };
}

@wrapMethod(RipperdocTokenPopup)
private final func SetTooltipsData() -> Void {
  let system: ref<RedGoldSystem> = RedGoldSystem.Get(this.GetPlayerControlledObject().GetGame());
  let stats: wref<UIInventoryItemStatsManager>;
  if IsDefined(system) && system.IsEnabled() && IsDefined(this.m_data) && IsDefined(this.m_data.baseItemData) {
    this.m_data.baseItemData.RedGoldRefetchStats();
    stats = this.m_data.baseItemData.GetStatsManager();
    system.Log("current-implant card: stats rebuilt (" + IntToString(stats.Size()) + " lines)");
  };
  wrappedMethod();
}

@wrapMethod(RipperdocTokenPopup)
protected cb func OnPressInput(evt: ref<inkPointerEvent>) -> Bool {
  this.RedGoldLogCandidates(evt, "press");
  return wrappedMethod(evt);
}

@wrapMethod(RipperdocTokenPopup)
protected cb func OnInputRelease(evt: ref<inkPointerEvent>) -> Bool {
  this.RedGoldLogCandidates(evt, "release");
  if evt.IsAction(this.RedGoldRerollAction()) {
    this.RedGoldDoReroll("key");
    return true;
  };
  return wrappedMethod(evt);
}

@wrapMethod(RipperdocTokenPopup)
protected cb func OnUninitialize() -> Bool {
  let system: ref<RedGoldSystem> = RedGoldSystem.Get(this.GetPlayerControlledObject().GetGame());
  if IsDefined(system) {
    system.ClearActivePopup(this);
  };
  return wrappedMethod();
}
