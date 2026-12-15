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
    @Published var closing = false
    func toggleHidden() {
        closing = expanded
        expanded.toggle()
    }
    @Published var dragging: String?
    @Published var destination: Destination?
    @Published var setup = false
    var keyboard = {}
    var refresh = {}
    var arrange = {}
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
    var layout: DrawerSize {
        DrawerSize(primary: section(false).count, hidden: section(true).count,
                   expanded:expanded, setup:setup, trusted:trusted, message:!message.isEmpty)
    }
    var resize: (CGSize) -> Void = { _ in }
}

struct Drawer: View {
    @ObservedObject var model: Model
    @ObservedObject private var updates = Updates.shared
    var body: some View {
        GeometryReader { geometry in
            stack.frame(width:geometry.size.width, alignment:.topLeading)
        }
    }

    private var stack: some View {
        VStack(spacing: 5) {
            if !model.trusted {
                VStack(spacing:8) {
                    Text("Allow Accessibility to open other apps’ menus, then click Refresh.").multilineTextAlignment(.center)
                    Button("Allow Accessibility…") {
                        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
                        if let url = URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                }.frame(height:80)
            } else {
                if model.setup {
                    HStack {
                        Text("⌘-drag icons to arrange them. Everything left of │ will hide. Keep any launcher on the right.").font(.callout)
                        Button("Done", action: model.finishSetup)
                    }.frame(height:52)
                }
                section(false)
                Rectangle().fill(.primary.opacity(0.13)).frame(height:1).padding(.horizontal,5)
            }
            HStack(spacing:12) {
                if model.trusted {
                    HStack(spacing:6) {
                        Image(systemName:"chevron.right").font(.caption.bold())
                            .frame(width:12,height:12)
                            .rotationEffect(.degrees(model.expanded ? 90 : 0))
                        Text(model.dragging == nil ? "Hidden" : "Drop to hide").fontWeight(.medium)
                        Text(String(model.section(true).count)).foregroundStyle(.secondary)
                        Spacer(minLength:0)
                    }.padding(.horizontal,6).frame(height:26)
                    .background(Color.accentColor.opacity(model.destination?.hidden == true ? 0.2 : 0),in:RoundedRectangle(cornerRadius:8))
                    .overlay(ClickArea(model:model,item:nil,hidden:true))
                    .help("Hold an icon and drag it here to hide it")
                    .accessibilityElement(children:.combine)
                    .accessibilityAction { model.toggleHidden() }
                } else { Text("Notch Drawer").font(.headline); Spacer() }
                if model.scanning { ProgressView().controlSize(.mini) }
                if updates.installing {
                    ProgressView().controlSize(.small).help("Updating Notch Drawer…")
                } else if let version = updates.available {
                    Button(action:updates.review) {
                        Image(systemName:"arrow.down.circle.fill").foregroundStyle(Color.accentColor)
                            .font(.system(size:16)).frame(width:22,height:24)
                    }.help("Update to Notch Drawer \(version)").accessibilityLabel("Update to \(version)")
                }
                Button(action:model.keyboard) {
                    Image(systemName:"keyboard").font(.system(size:15)).frame(width:26,height:24)
                }.help("Switch keyboard language").accessibilityLabel("Input")
                Button(action:model.refresh) {
                    Image(systemName:"arrow.clockwise").frame(width:24,height:24)
                }.help("Refresh • Right-click for settings").accessibilityLabel("Refresh")
                .contextMenu {
                    Button("Arrange Menu Bar…", action:model.arrange)
                    Toggle("Open at Login", isOn: Binding(get: { LoginItem.enabled }, set: LoginItem.setEnabled))
                    Divider()
                    Button("Check for Updates…") { updates.check() }.disabled(updates.installing)
                    Toggle("Automatically Check for Updates", isOn:$updates.automatic)
                    if model.setup { Button("Finish Setup", action:model.finishSetup) }
                }
                Button { NSApp.terminate(nil) } label: {
                    Image(systemName:"power").frame(width:24,height:24)
                }.disabled(updates.installing).help("Quit Notch Drawer").accessibilityLabel("Quit Notch Drawer")
            }.buttonStyle(.borderless).frame(height:26)
            if model.trusted && (model.expanded || model.closing) {
                section(true).allowsHitTesting(model.expanded).accessibilityHidden(!model.expanded)
            }
            if !model.message.isEmpty { Text(model.message).font(.callout).frame(height:44) }
        }
        .padding(.horizontal,12).padding(.vertical,10)
        // A fixed outer proposal pins the stack even when SwiftUI inserts
        // the next row before AppKit starts resizing the window.
        .frame(maxWidth:.infinity)
        .frame(height: canvasHeight, alignment:.top)
        .onChange(of:model.layout.size) { _, size in model.resize(size) }
    }

    private var canvasHeight: CGFloat {
        let layout = model.layout
        return layout.size.height + (model.closing && !model.expanded ? layout.grid(layout.hidden) + 5 : 0)
    }

    @ViewBuilder func section(_ hidden: Bool) -> some View {
        let list = model.section(hidden)
        let layout = model.layout
        if list.isEmpty {
            Text(hidden ? "Drag an app here to hide it" : (model.scanning ? "Finding apps…" : "Drop apps here to show them"))
                .foregroundStyle(.secondary).frame(maxWidth:.infinity).frame(height:38)
                .background(Color.accentColor.opacity(model.destination?.hidden == hidden ? 0.15 : 0.035), in: RoundedRectangle(cornerRadius:10))
                .overlay(ClickArea(model:model, item:nil, hidden:hidden))
        } else {
            let grid = LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:0),count:layout.columns),spacing:0) {
                ForEach(list) { item in Tile(model:model,item:item,hidden:hidden) }
            }
            if layout.rows(list.count) > 4 {
                ScrollView { grid }.frame(height:layout.grid(list.count))
            } else {
                grid.frame(height:layout.grid(list.count))
            }
        }
    }
}

struct Tile: View {
    @ObservedObject var model: Model
    let item: Item
    let hidden: Bool
    @State private var hovering = false
    var body: some View {
        let image = Glyphs.image(item)
        Image(nsImage:image).renderingMode(image.isTemplate ? .template : .original)
        .resizable().scaledToFit().frame(width:image.isTemplate ? 22 : 24,height:image.isTemplate ? 20 : 24)
        .frame(maxWidth:.infinity).frame(height:38)
        .background(.primary.opacity(hovering ? 0.11 : 0), in: RoundedRectangle(cornerRadius:10))
        .opacity(model.dragging == item.id ? 0.4 : 1)
        .overlay(alignment: model.destination?.after == true ? .trailing : .leading) {
            if model.destination?.id == item.id { Capsule().fill(Color.accentColor).frame(width: 3, height: 26) }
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
                let image = Glyphs.image(selected)
                let view = NSImageView(image:image)
                view.frame.size = NSSize(width:24,height:24)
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
            ghost.setFrameOrigin(CGPoint(x:p.x-12,y:p.y-12))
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
                else if hiddenSection { model.toggleHidden() }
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
