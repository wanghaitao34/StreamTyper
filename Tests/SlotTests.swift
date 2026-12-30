// From the project root on macOS:
// swiftc StreamTyper/{Typer,HotKeyManager,Localization}.swift Tests/SlotTests.swift -o /tmp/StreamTyperSlotTests
// /tmp/StreamTyperSlotTests
import Carbon
import Foundation

@main
struct SlotTests {
    @MainActor static func main() {
        let suite = "StreamTyper.SlotTests.\(UUID())"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let typer = Typer(defaults: defaults)
        precondition(typer.slots.count == 4 && !typer.canRemoveSlot)

        let first = typer.slots[0].id
        let second = typer.slots[1].id
        let third = typer.slots[2].id
        typer[contentFor: first] = "First"
        typer[contentFor: second] = "Second"
        typer[contentFor: third] = "第三条"
        typer.removeSlot(id: second)
        precondition(typer.slots.count == 4 && typer.slots[1].content == "Second")
        for _ in 0..<10 { typer.addSlot() }
        precondition(typer.slots.count == 9 && !typer.canAddSlot)
        precondition(Set(typer.slots.map(\.id)).count == 9)
        precondition(typer.slots.dropFirst(3).allSatisfy { $0.content.isEmpty })

        let restored = Typer(defaults: defaults)
        precondition(restored.slots.count == 9)
        precondition(restored.slots.allSatisfy { $0.content.isEmpty })

        typer.removeSlot(id: second)
        typer[contentFor: second] = "Late edit"
        typer.removeSlot(id: second)
        precondition(typer.slots.count == 8 && typer.canAddSlot)
        precondition(typer.slots[1].id == third && typer.slots[1].content == "第三条")
        typer.moveSlot(id: first, to: third)
        typer[contentFor: first] = "Updated"
        precondition(typer.slots.prefix(2).map(\.content) == ["第三条", "Updated"])
        typer.moveSlot(id: first, to: third)
        precondition(typer.slots.prefix(2).map(\.id) == [first, third])
        typer.addSlot()
        precondition(typer.slots.count == 9 && typer.slots[8].content.isEmpty)

        let keys = [kVK_ANSI_V, kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4,
                    kVK_ANSI_5, kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]
        for count in (4...9).reversed() {
            precondition(typer.slots.count == count)
            precondition(Typer(defaults: defaults).slots.count == count)
            precondition(HotKeyManager.keyCodes(slotCount: count) == Array(keys.prefix(count + 1)))
            if let last = typer.slots.last { typer.removeSlot(id: last.id) }
        }
        precondition(typer.slots.count == 4 && !typer.canRemoveSlot)
        for invalid in [-1, 0, 3] {
            defaults.set(invalid, forKey: "ClipboardSlotCount")
            precondition(Typer(defaults: defaults).slots.count == 4)
        }
        defaults.set(100, forKey: "ClipboardSlotCount")
        precondition(Typer(defaults: defaults).slots.count == 9)
        print("Slot tests passed")
    }
}
