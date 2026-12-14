import Cocoa
import SwiftUI

final class Model: ObservableObject {
    @Published var items = [Item]()
    @Published var message = ""
    @Published var scanning = false
    @Published var trusted = false
    var refresh = {}
    var choose: (Item, Bool) -> Void = { _,_ in }
}

struct Drawer: View {
    @ObservedObject var model: Model
    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "rectangle.topthird.inset.filled")
                Text("NotchShelf").font(.headline)
                Spacer()
                if model.scanning { ProgressView().controlSize(.small) }
                else if !model.items.isEmpty {
                    Text("\(model.items.count) items").foregroundStyle(.secondary)
                }
                Button(action: model.refresh) { Image(systemName: "arrow.clockwise") }.help("Refresh")
                Button { NSApp.terminate(nil) } label: { Image(systemName: "power") }.help("Quit NotchShelf")
            }.buttonStyle(.borderless)
            if !model.trusted {
                Text("Allow Accessibility to find and open other apps’ menus. After enabling it, click Refresh.").multilineTextAlignment(.center)
                Button("Allow Accessibility…") {
                    let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
                    _ = AXIsProcessTrustedWithOptions(options)
                    if let url = URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                        NSWorkspace.shared.open(url)
                    }
                }
            } else if model.items.isEmpty {
                Text(model.scanning ? "Finding menu bar items…" : "No accessible items found. Try Refresh.").frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 63), spacing: 4)], spacing: 5) {
                        ForEach(model.items.indices, id: \.self) { i in
                            Tile(item: model.items[i], action: model.choose)
                        }
                    }
                }
            }
            if !model.message.isEmpty { Text(model.message).font(.callout) }
            else if model.trusted && !model.items.isEmpty {
                HStack(spacing: 5) {
                    Circle().fill(Color.accentColor).frame(width: 6,height: 6)
                    Text("Offscreen")
                    Spacer()
                    Text("Click or right-click an item")
                }.font(.caption).foregroundStyle(.secondary)
            }
        }.padding(16).frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct Tile: View {
    let item: Item
    let action: (Item, Bool) -> Void
    @State private var hovering = false
    var body: some View {
        VStack(spacing: 4) {
            if let symbol = systemSymbol {
                Image(systemName: symbol).font(.system(size: 21)).frame(height: 30)
            } else if let icon = NSRunningApplication(processIdentifier: item.pid)?.icon {
                Image(nsImage: icon).resizable().frame(width: 30,height: 30)
            } else { Image(systemName: "menubar.rectangle").frame(height: 30) }
            Text(label).font(.system(size: 11)).lineLimit(1).truncationMode(.tail)
        }
        .frame(maxWidth: .infinity, minHeight: 62)
        .background(.primary.opacity(hovering ? 0.11 : 0.035), in: RoundedRectangle(cornerRadius: 12))
        .overlay(alignment: .topTrailing) {
            if item.hidden { Circle().fill(Color.accentColor).frame(width: 6,height: 6).padding(6) }
        }
        .overlay(ClickArea { action(item, $0) })
        .onHover { hovering = $0 }
        .help(item.name == item.detail ? item.name : item.name + " — " + item.detail)
        .accessibilityElement(children: .ignore).accessibilityLabel(label)
        .accessibilityAction { action(item, false) }
    }
    var system: Bool { ["com.apple.controlcenter","com.apple.systemuiserver"].contains(NSRunningApplication(processIdentifier: item.pid)?.bundleIdentifier ?? "") }
    var label: String {
        if item.name == "TextInputMenuAgent" { return "Input" }
        if system { return String(item.detail.prefix { $0 != "," }) }
        return item.name
    }
    var systemSymbol: String? {
        if item.name == "TextInputMenuAgent" { return "keyboard" }
        guard system else { return nil }
        for (word, symbol) in [("wi-fi","wifi"),("battery","battery.75percent"),("clock","clock"),("sound","speaker.wave.2"),("display","display"),("focus","moon"),("spotlight","magnifyingglass"),("bluetooth","bolt.horizontal"),("control cent","switch.2")] {
            if label.lowercased().replacingOccurrences(of: "‑", with: "-").contains(word) { return symbol }
        }
        return "menubar.rectangle"
    }
}

struct ClickArea: NSViewRepresentable {
    let click: (Bool) -> Void
    class Target: NSView {
        var click: (Bool) -> Void = { _ in }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        // Let the original click finish before the owner starts tracking its native menu.
        private var pending: (() -> Void)?
        private func arm(_ right: Bool) {
            let selected = click
            pending = { selected(right) }
        }
        private func finish(_ event: NSEvent) {
            defer { pending = nil }
            guard bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
            pending?()
        }
        override func mouseDown(with event: NSEvent) { arm(event.modifierFlags.contains(.control)) }
        override func rightMouseDown(with event: NSEvent) { arm(true) }
        override func mouseUp(with event: NSEvent) { finish(event) }
        override func rightMouseUp(with event: NSEvent) { finish(event) }
    }
    func makeNSView(context: Context) -> Target { Target() }
    func updateNSView(_ view: Target, context: Context) { view.click = click }
}
