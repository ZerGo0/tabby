import Carbon.HIToolbox

enum SwitcherCommand: Equatable {
  case next, previous, focus, cancel, close, minimize, quit, hide

  init?(keyCode: Int, shift: Bool) {
    switch keyCode {
    case kVK_Tab: self = shift ? .previous : .next
    case kVK_RightArrow, kVK_DownArrow: self = .next
    case kVK_LeftArrow, kVK_UpArrow: self = .previous
    case kVK_Return, kVK_ANSI_KeypadEnter: self = .focus
    case kVK_Escape: self = .cancel
    case kVK_ANSI_W: self = .close
    case kVK_ANSI_M: self = .minimize
    case kVK_ANSI_Q: self = .quit
    case kVK_ANSI_H: self = .hide
    default: return nil
    }
  }
}
