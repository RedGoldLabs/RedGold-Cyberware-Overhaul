// RedGold Cyberware Overhaul - default reroll key (R) without any setup.
// The upgrade popup does not receive most input actions, so RedGold listens to raw key presses
// through Codeware's "Input/Key" event and rerolls when an upgrade popup is open.
// Without Codeware this compiles to a no-op and the CET hotkey remains the way to reroll.

@if(ModuleExists("Codeware"))
public class RedGoldKeyListener extends IScriptable {
  private let m_system: wref<RedGoldSystem>;

  public final static func Create(system: ref<RedGoldSystem>) -> ref<RedGoldKeyListener> {
    let listener: ref<RedGoldKeyListener> = new RedGoldKeyListener();
    listener.m_system = system;
    GameInstance.GetCallbackSystem().RegisterCallback(n"Input/Key", listener, n"OnKeyInput");
    return listener;
  }

  private cb func OnKeyInput(evt: ref<KeyInputEvent>) {
    let system: ref<RedGoldSystem> = this.m_system;
    let key: Int32;
    if !IsDefined(system) || !system.PaidReroll() {
      return;
    };
    key = system.RerollKeyCode();
    if key > 0 && Equals(evt.GetAction(), EInputAction.IACT_Release) && EnumInt(evt.GetKey()) == key
      && !evt.IsShiftDown() && !evt.IsControlDown() && !evt.IsAltDown() {
      system.TriggerRerollFrom("default key");
    };
  }
}

@if(ModuleExists("Codeware"))
public func RedGoldCreateKeyListener(system: ref<RedGoldSystem>) -> ref<IScriptable> {
  return RedGoldKeyListener.Create(system);
}

@if(!ModuleExists("Codeware"))
public func RedGoldCreateKeyListener(system: ref<RedGoldSystem>) -> ref<IScriptable> {
  return null;
}
