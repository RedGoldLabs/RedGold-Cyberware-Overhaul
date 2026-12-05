// RedGold Cyberware Overhaul - default reroll key (R) and controller button (Y/Triangle) without any setup.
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

  private let m_lastWasPad: Bool;

  private cb func OnKeyInput(evt: ref<KeyInputEvent>) {
    let system: ref<RedGoldSystem> = this.m_system;
    let code: Int32;
    let isPad: Bool;
    let released: Bool;
    if !IsDefined(system) || !system.PaidReroll() || !system.PopupOpen() {
      return;
    };
    code = EnumInt(evt.GetKey());
    isPad = RedGoldSystem.IsPadKey(code);
    released = Equals(evt.GetAction(), EInputAction.IACT_Release);
    if !Equals(evt.GetAction(), EInputAction.IACT_Press) && !released {
      return; // ignore stick axes and other analog events
    };
    if released {
      system.Log("popup key (release): " + EnumValueToString("EInputKey", Cast<Int64>(code)));
    };
    if NotEquals(isPad, this.m_lastWasPad) {
      this.m_lastWasPad = isPad;
      system.OnInputDevice(isPad);
    };
    if !released || evt.IsShiftDown() || evt.IsControlDown() || evt.IsAltDown() {
      return;
    };
    if isPad && system.PadKeyCode() > 0 && code == system.PadKeyCode() {
      system.TriggerRerollFrom("controller button");
    } else {
      if !isPad && system.RerollKeyCode() > 0 && code == system.RerollKeyCode() {
        system.TriggerRerollFrom("default key");
      };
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
