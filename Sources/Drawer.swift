import Cocoa
import SwiftUI

struct Destination: Equatable {
    let hidden: Bool
    let id: String?
    var after = false
}

final class Model: ObservableObject {
    @Published var items = [Item]()
    private let defaults: UserDefaults
    @Published var order: ShelfOrder
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        order = ShelfOrder.load(defaults)
    }
    @Published var message = ""
    @Published var scanning = false
    @Published var trusted = false
    @Published var expanded = false
    @Published var dragging: String?
    @Published var destination: Destination?
    @Published var setup = false
    var keyboard = {}
    var refresh = {}
    var finishSetup = {}
    var choose: (Item, Bool) -> Void = { _,_ in }
    let targets = NSHashTable<ClickArea.Target>.weakObjects()

    func update(_ found: [Item]) {
        guard dragging == nil else { return }
        items = found.filter { !$0.native }
        order.include(items.map(\.id))
        order.save(defaults)
    }

    func section(_ hidden: Bool) -> [Item] {
        (hidden ? order.hidden : order.main).compactMap { id in items.first { $0.id == id } }
    }

    func move(_ id: String, to target: Destination) {
        order.move(id, toHidden: target.hidden, target: target.id, after: target.after)
        order.save(defaults)
    }

    func cancel() {
        dragging = nil
        destination = nil
    }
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
                Button(action: model.keyboard) {
                    Label("Input", systemImage: "keyboard").labelStyle(.titleAndIcon)
                }.help("Switch keyboard language")
                Button(action: model.refresh) { Image(systemName: "arrow.clockwise") }.help("Refresh")
            }.buttonStyle(.borderless)
            if !model.trusted {
                Text("Allow Accessibility to find and open other apps’ menus. Then click Refresh.").multilineTextAlignment(.center)
                Button("Allow Accessibility…") {
                    _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
                    if let url = URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                        NSWorkspace.shared.open(url)
                    }
                }
            } else {
                if model.setup {
                    HStack {
                        Text("⌘-drag icons to arrange them. Everything left of │ will hide. Keep NotchShelf on the right.").font(.callout).fixedSize(horizontal:false, vertical:true)
                        Button("Done", action: model.finishSetup)
                    }
                }
                section(false)
                Divider()
                HStack {
                    Image(systemName: model.expanded ? "chevron.down" : "chevron.right").font(.caption.bold())
                    Text("Hidden").fontWeight(.medium)
                    Text(String(model.section(true).count)).foregroundStyle(.secondary)
                    Spacer()
                    Text(model.dragging == nil ? "Hold and drag to organise" : "Drop here to hide").font(.caption).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 9).frame(height: 32)
                .background(Color.accentColor.opacity(model.destination?.hidden == true ? 0.18 : 0.05), in: RoundedRectangle(cornerRadius: 10))
                .overlay(ClickArea(model: model, item:nil, hidden:true))
                .accessibilityElement(children: .combine)
                .accessibilityAction { model.expanded.toggle() }
                if model.expanded { section(true) }
            }
            if !model.message.isEmpty { Text(model.message).font(.callout).fixedSize(horizontal:false, vertical:true) }
        }.padding(16).frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder func section(_ hidden: Bool) -> some View {
        let list = model.section(hidden)
        if list.isEmpty {
            Text(hidden ? "Drag an app here to hide it" : (model.scanning ? "Finding apps…" : "Drop apps here to show them"))
                .foregroundStyle(.secondary).frame(maxWidth:.infinity, maxHeight:.infinity)
                .background(Color.accentColor.opacity(model.destination?.hidden == hidden ? 0.15 : 0.03), in: RoundedRectangle(cornerRadius:12))
                .overlay(ClickArea(model:model, item:nil, hidden:hidden))
        } else {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 63), spacing: 4)], spacing: 5) {
                    ForEach(list) { item in Tile(model:model, item:item, hidden:hidden) }
                }
            }.frame(maxHeight:.infinity)
        }
    }
}

struct Tile: View {
    @ObservedObject var model: Model
    let item: Item
    let hidden: Bool
    @State private var hovering = false
    var body: some View {
        VStack(spacing: 4) {
            if let icon = NSRunningApplication(processIdentifier: item.pid)?.icon {
                Image(nsImage: icon).resizable().frame(width: 30,height: 30)
            } else { Image(systemName: "menubar.rectangle").frame(height: 30) }
            Text(item.name).font(.system(size: 11)).lineLimit(1).truncationMode(.tail)
        }
        .frame(maxWidth: .infinity, minHeight: 62)
        .background(.primary.opacity(hovering ? 0.11 : 0.035), in: RoundedRectangle(cornerRadius: 12))
        .opacity(model.dragging == item.id ? 0.4 : 1)
        .overlay(alignment: model.destination?.after == true ? .trailing : .leading) {
            if model.destination?.id == item.id { Capsule().fill(Color.accentColor).frame(width: 3, height: 44) }
        }
        .overlay(ClickArea(model:model, item:item, hidden:hidden))
        .onHover { hovering = $0 }
        .help(item.name == item.detail ? item.name : item.name + " — " + item.detail)
        .accessibilityElement(children: .ignore).accessibilityLabel(item.name)
        .accessibilityAction { model.choose(item, false) }
        .accessibilityAction(named: Text(hidden ? "Restore" : "Hide")) {
            model.move(item.id, to: Destination(hidden: !hidden, id:nil))
        }
    }
}

struct ClickArea: NSViewRepresentable {
    let model: Model
    let item: Item?
    let hidden: Bool

    class Target: NSView {
        weak var model: Model?
        var item: Item?
        var hiddenSection = false
        var timer: Timer?
        var pressed: Item?
        var secondary = false
        var ghost: NSImageView?
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        private func arm(_ right: Bool) {
            secondary = right
            pressed = item
            guard !right, let selected = item else { return }
            let timer = Timer(timeInterval:0.3, repeats:false) { [weak self] _ in
                guard let self, let window, window.isVisible, let model, pressed?.id == selected.id else { return }
                model.dragging = selected.id
                let image = NSRunningApplication(processIdentifier:selected.pid)?.icon ?? NSImage()
                let view = NSImageView(image:image)
                view.frame.size = NSSize(width:40,height:40)
                view.imageScaling = .scaleProportionallyUpOrDown
                window.contentView?.addSubview(view)
                ghost = view
                track(window.mouseLocationOutsideOfEventStream)
            }
            self.timer = timer
            RunLoop.main.add(timer, forMode:.common)
        }

        func track(_ point: CGPoint) {
            guard let model, let window, let root = window.contentView, let ghost else { return }
            let p = root.convert(point, from:nil)
            ghost.setFrameOrigin(CGPoint(x:p.x-20,y:p.y-20))
            model.destination = nil
            guard root.bounds.contains(p) else { return }
            var best: CGFloat = .infinity
            for target in model.targets.allObjects where target.window === window && !target.visibleRect.isEmpty {
                let clipped = target.bounds.intersection(target.visibleRect)
                guard !clipped.isEmpty else { continue }
                let rect = target.convert(clipped, to:nil)
                let distance = hypot(max(0,abs(point.x-rect.midX)-rect.width/2),max(0,abs(point.y-rect.midY)-rect.height/2))
                guard distance < best, distance < 40 else { continue }
                best = distance
                model.destination = Destination(hidden:target.hiddenSection,id:target.item?.id,after:point.x > rect.midX)
            }
        }

        func reset() {
            timer?.invalidate()
            timer = nil
            ghost?.removeFromSuperview()
            ghost = nil
            pressed = nil
            model?.cancel()
        }
        private func finish(_ event: NSEvent) {
            defer { reset() }
            guard let model else { return }
            if ghost != nil {
                guard let id = model.dragging else { return }
                track(event.locationInWindow)
                if let target = model.destination { model.move(id, to:target) }
            } else if bounds.contains(convert(event.locationInWindow, from:nil)) {
                if let selected = pressed { model.choose(selected,secondary) }
                else if hiddenSection { model.expanded.toggle() }
            }
        }
        override func mouseDown(with event: NSEvent) { arm(event.modifierFlags.contains(.control)) }
        override func rightMouseDown(with event: NSEvent) { arm(true) }
        override func mouseDragged(with event: NSEvent) { track(event.locationInWindow) }
        override func mouseUp(with event: NSEvent) { finish(event) }
        override func rightMouseUp(with event: NSEvent) { finish(event) }
    }
    func makeNSView(context: Context) -> Target {
        let view = Target()
        view.model = model
        model.targets.add(view)
        return view
    }
    func updateNSView(_ view: Target, context: Context) {
        view.item = item
        view.hiddenSection = hidden
    }
}
