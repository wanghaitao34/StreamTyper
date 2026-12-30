//
//  ContentView.swift
//  StreamTyper
//
//  Created by Hector on 9/12/2025.
//

import SwiftUI
import ApplicationServices
import Combine
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var isTrusted: Bool = AXIsProcessTrusted()
    @ObservedObject private var typer = Typer.shared
    @ObservedObject private var languageManager = LanguageManager.shared
    @State private var clipboardPreview: String = ""
    
    // Timer to check clipboard content periodically
    let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()
    
    // Adaptive colors that follow system light/dark mode
    static let baseBg = Color(nsColor: .windowBackgroundColor)
    static let cardFill = Color(nsColor: .controlBackgroundColor)
    
    var body: some View {
        VStack(spacing: 0) {
            HeaderView(isTrusted: isTrusted)
            
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 16) {
                        LanguageSection()
                        HotkeysSection(slotCount: typer.slots.count)
                        SpeedControlSection(typer: typer)
                        NewlineModeSection(typer: typer)
                        ClipboardSlotsSection(typer: typer)
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 20)
                }
                .onChange(of: typer.slots.count) { previous, current in
                    if current > previous, let last = typer.slots.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Self.baseBg)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            isTrusted = AXIsProcessTrusted()
        }
        .onReceive(timer) { _ in
            // Keep timer for potential future use or remove if unused
        }
    }
}

struct GlassCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    var body: some View {
        content
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(ContentView.cardFill)
            )
    }
}

struct LanguageSection: View {
    @ObservedObject var manager = LanguageManager.shared
    
    var body: some View {
        GlassCard {
            HStack {
                Text(manager.t(.language))
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
                Picker("", selection: $manager.currentLanguage) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.rawValue).tag(lang)
                    }
                }
                .frame(width: 150)
            }
        }
    }
}

struct HeaderView: View {
    let isTrusted: Bool
    @ObservedObject var manager = LanguageManager.shared
    
    var body: some View {
        HStack(spacing: 14) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            
            VStack(alignment: .leading, spacing: 3) {
                Text("StreamTyper")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Text(manager.t(.subtitle))
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Label(manager.t(.ready), systemImage: "checkmark.circle.fill")
                .foregroundColor(Color.green)
                .font(.system(size: 12, weight: .medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.green.opacity(0.12))
                .clipShape(Capsule())
        }
        .padding(.horizontal, 24)
        .padding(.top, 36)
        .padding(.bottom, 14)
    }
}

struct HotkeysSection: View {
    let slotCount: Int
    @ObservedObject var manager = LanguageManager.shared
    
    var body: some View {
        GlassCard {
            VStack(spacing: 12) {
                Text(manager.t(.globalHotkeys))
                    .font(.system(size: 14, weight: .semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                HStack(spacing: 8) {
                    KeyView(symbol: "⌘", text: "Cmd")
                    KeyView(symbol: "⇧", text: "Shift")
                    KeyView(symbol: "⌥", text: "Opt")
                    Text("+")
                        .foregroundStyle(.tertiary)
                        .font(.system(size: 16, weight: .medium))
                    KeyView(symbol: "V", text: "Paste")
                }
                
                Text(String(format: manager.t(.hotkeyDescription), slotCount))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct SpeedControlSection: View {
    @ObservedObject var typer: Typer
    @ObservedObject var manager = LanguageManager.shared
    
    var body: some View {
        GlassCard {
            VStack(spacing: 12) {
                HStack {
                    Text(manager.t(.typingSpeed))
                        .font(.system(size: 14, weight: .semibold))
                    Spacer()
                    Text(String(format: "%.0f %@", 1.0 / typer.typingDelay, manager.t(.charsPerSecond)))
                        .font(.monospacedDigit(.callout)())
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(ContentView.baseBg)
                        .clipShape(Capsule())
                }
                
                Slider(value: $typer.typingDelay, in: 0.005...0.2) {
                    Text(manager.t(.speed))
                } minimumValueLabel: {
                    Image(systemName: "hare")
                        .foregroundStyle(.secondary)
                } maximumValueLabel: {
                    Image(systemName: "tortoise")
                        .foregroundStyle(.secondary)
                }
                .tint(.accentColor)
            }
        }
    }
}

struct NewlineModeSection: View {
    @ObservedObject var typer: Typer
    @ObservedObject var manager = LanguageManager.shared
    
    var body: some View {
        GlassCard {
            VStack(spacing: 12) {
                Text(manager.t(.newlineHandling))
                    .font(.system(size: 14, weight: .semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                Picker(manager.t(.newlineMode), selection: $typer.newlineMode) {
                    ForEach(NewlineMode.allCases) { mode in
                        Text(mode.localizedName).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .id(manager.currentLanguage)
            }
        }
    }
}

struct ClipboardSlotsSection: View {
    @ObservedObject var typer: Typer
    @ObservedObject var manager = LanguageManager.shared
    @State private var isEditing = false
    @State private var draggedID: UUID?
    @FocusState private var focusedID: UUID?
    
    var body: some View {
        GlassCard {
            VStack(spacing: 12) {
                HStack {
                    Text(manager.t(.clipboardSlots))
                        .font(.system(size: 14, weight: .semibold))
                    Text("\(typer.slots.count) / \(Typer.maximumSlotCount)")
                        .font(.system(size: 11))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(ContentView.baseBg, in: Capsule())
                    Spacer()
                    if isEditing {
                        Button {
                            typer.addSlot()
                            focusedID = typer.slots.last?.id
                        } label: {
                            Label(manager.t(.addSlot), systemImage: "plus")
                        }
                        .disabled(!typer.canAddSlot)
                        .help(typer.canAddSlot ? manager.t(.addSlot) :
                              String(format: manager.t(.slotLimit), Typer.maximumSlotCount))
                        Button(manager.t(.done)) { isEditing = false }
                            .buttonStyle(.borderedProminent)
                    } else {
                        Text(manager.t(.dragToReorder))
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                        Button(manager.t(.editSlots)) { isEditing = true }
                    }
                }
                .controlSize(.small)

                ForEach(Array(typer.slots.enumerated()), id: \.element.id) { index, slot in
                    ClipboardSlotRow(
                        number: index + 1,
                        id: slot.id,
                        content: $typer[contentFor: slot.id],
                        draggedID: $draggedID,
                        focusedID: $focusedID,
                        isEditing: isEditing,
                        canRemove: typer.canRemoveSlot,
                        remove: { typer.removeSlot(id: slot.id) }
                    )
                    .id(slot.id)
                    .onDrop(of: [.text], delegate: DropViewDelegate(
                        destinationID: slot.id, typer: typer, draggedID: $draggedID
                    ))
                }
            }
        }
    }
}

struct ClipboardSlotRow: View {
    let number: Int
    let id: UUID
    @Binding var content: String
    @Binding var draggedID: UUID?
    let focusedID: FocusState<UUID?>.Binding
    let isEditing: Bool
    let canRemove: Bool
    let remove: () -> Void
    @State private var confirmingRemoval = false
    @ObservedObject var manager = LanguageManager.shared
    
    var body: some View {
        HStack {
            if isEditing {
                Button(role: .destructive) {
                    if content.isEmpty {
                        remove()
                    } else {
                        confirmingRemoval = true
                    }
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(canRemove ? Color.red : Color.secondary)
                        .frame(width: 22, height: 22)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!canRemove)
                .accessibilityLabel("\(manager.t(.deleteSlot)) \(number)")
                .help(canRemove ? manager.t(.deleteSlot) :
                      String(format: manager.t(.slotMinimum), Typer.minimumSlotCount))
            }

            Text("\(number)")
                .font(.headline)
                .foregroundStyle(.secondary)
                .frame(width: 24)

            TextField(manager.t(.emptySlot), text: $content)
                .textFieldStyle(.roundedBorder)
                .focused(focusedID, equals: id)

            if !isEditing {
                Button {
                    content = ""
                } label: {
                    Image(systemName: "xmark.circle")
                }
                .accessibilityLabel("\(manager.t(.clearSlot)) \(number)")
                .help(manager.t(.clearSlot))
                .buttonStyle(.borderless)
                .disabled(content.isEmpty)
            }
            
            Image(systemName: "line.3.horizontal")
                .foregroundStyle(.secondary)
                .frame(width: 22, height: 22)
                .contentShape(Rectangle())
                .help(manager.t(.dragToReorder))
                .onDrag {
                    draggedID = id
                    return NSItemProvider(object: id.uuidString as NSString)
                }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(ContentView.baseBg)
        )
        .alert(String(format: manager.t(.deleteSlotTitle), number), isPresented: $confirmingRemoval) {
            Button(manager.t(.deleteSlot), role: .destructive, action: remove)
            Button(manager.t(.cancel), role: .cancel) {}
        } message: {
            Text(manager.t(.deleteSlotMessage))
        }
    }
}

struct PermissionWarningSection: View {
    @ObservedObject var manager = LanguageManager.shared
    
    var body: some View {
        VStack(spacing: 12) {
            Text(manager.t(.permissionTitle))
                .font(.headline)
                .foregroundStyle(.red)
            
            Text(manager.t(.permissionDesc))
                .font(.caption)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            
            Button(manager.t(.openSettings)) {
                let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
                NSWorkspace.shared.open(url)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color.red.opacity(0.05))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.red.opacity(0.2), lineWidth: 1)
        )
    }
}

struct KeyView: View {
    let symbol: String
    let text: String
    @Environment(\.colorScheme) private var colorScheme
    
    var body: some View {
        VStack(spacing: 3) {
            Text(symbol)
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.primary)
            Text(text)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(.secondary)
        }
        .frame(width: 56, height: 52)
        .background(
            ZStack {
                // Bottom edge (3D depth)
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(colorScheme == .dark
                          ? Color.white.opacity(0.06)
                          : Color.black.opacity(0.12))
                    .offset(y: 2)
                
                // Key face
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(colorScheme == .dark
                          ? Color.white.opacity(0.10)
                          : Color(nsColor: .controlBackgroundColor))
                
                // Top highlight
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                colorScheme == .dark ? Color.white.opacity(0.12) : Color.white.opacity(0.9),
                                Color.clear
                            ],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(
                    colorScheme == .dark
                    ? Color.white.opacity(0.15)
                    : Color.black.opacity(0.15),
                    lineWidth: 0.5
                )
        )
        .shadow(
            color: colorScheme == .dark
            ? Color.black.opacity(0.5)
            : Color.black.opacity(0.18),
            radius: 1, y: 2
        )
    }
}

struct DropViewDelegate: DropDelegate {
    let destinationID: UUID
    let typer: Typer
    @Binding var draggedID: UUID?
    
    func dropUpdated(info: DropInfo) -> DropProposal? {
        return DropProposal(operation: .move)
    }
    
    func performDrop(info: DropInfo) -> Bool {
        draggedID = nil
        return true
    }
    
    func dropEntered(info: DropInfo) {
        guard let draggedID else { return }
        withAnimation {
            typer.moveSlot(id: draggedID, to: destinationID)
        }
    }
}

#Preview {
    ContentView()
}
