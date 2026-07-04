import AppKit

// Never becomes key: the drawer is entirely mouse-driven (no text input),
// and without key status keyboard focus can never land on a control and
// draw a focus ring around it.
final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
