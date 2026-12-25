// DesktopOverlay: shows wallpaper.<ext> (kept next to this program)
// on every screen, above the system wallpaper and below the desktop icons.
// Based on DesktopOverlay by iamrobertorodriguez.
import AppKit
import Carbon.HIToolbox  // global keyboard shortcut

let executable = Bundle.main.executableURL!.resolvingSymlinksInPath()
let folder = executable.deletingLastPathComponent()

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var windows: [NSWindow] = []
    private var statusItem: NSStatusItem?
    private var image: NSImage?
    private var shownVersion = ""

    func applicationDidFinishLaunching(_ notification: Notification) {
        addQuitMenu()
        addQuitShortcut()
        NotificationCenter.default.addObserver(
            self, selector: #selector(draw),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        Timer.scheduledTimer(
            timeInterval: 0.5, target: self, selector: #selector(reload),
            userInfo: nil, repeats: true)
        reload()
    }

    /// Loads the newest wallpaper if it changed. On failure the old one stays.
    @objc private func reload() {
        let keys: Set<URLResourceKey> = [.contentModificationDateKey, .fileSizeKey]
        let types = ["jpg", "jpeg", "png", "heic", "tiff", "bmp", "webp"]

        let newest = types
            .compactMap { type -> (url: URL, date: Date, size: Int)? in
                let url = folder.appendingPathComponent("wallpaper.\(type)")
                guard let info = try? url.resourceValues(forKeys: keys),
                      let date = info.contentModificationDate,
                      let size = info.fileSize else { return nil }
                return (url, date, size)
            }
            .max { $0.date < $1.date }

        guard let file = newest else { return }
        let version = "\(file.url.path)|\(file.date.timeIntervalSince1970)|\(file.size)"
        guard version != shownVersion,
              let data = try? Data(contentsOf: file.url),
              let newImage = NSImage(data: data), newImage.isValid else { return }

        image = newImage
        shownVersion = version
        draw()
    }

    /// Replaces the overlay windows, one per screen.
    @objc private func draw() {
        guard let image, !NSScreen.screens.isEmpty else { return }
        let oldWindows = windows
        windows = NSScreen.screens.map { makeWindow(on: $0, showing: image) }
        oldWindows.forEach { $0.close() }
    }

    private func makeWindow(on screen: NSScreen, showing image: NSImage) -> NSWindow {
        let window = NSWindow(
            contentRect: screen.frame, styleMask: .borderless,
            backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false  // ARC already owns it
        window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.ignoresMouseEvents = true
        window.hasShadow = false
        window.backgroundColor = .black

        let view = NSView()
        view.layer = CALayer()
        view.wantsLayer = true
        view.layer?.contents = image
        view.layer?.contentsGravity = .resizeAspectFill
        view.layer?.masksToBounds = true
        window.contentView = view

        window.orderFront(nil)
        return window
    }

    /// Control + Option + Command + Q quits from any app.
    private func addQuitShortcut() {
        var event = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { NSApp.terminate(nil) }
            return noErr
        }, 1, &event, nil, nil)

        var hotKey: EventHotKeyRef?
        let status = RegisterEventHotKey(
            UInt32(kVK_ANSI_Q), UInt32(controlKey | optionKey | cmdKey),
            EventHotKeyID(signature: 0x444F_564C, id: 1),
            GetApplicationEventTarget(), 0, &hotKey)
        if status != noErr { NSLog("Quit shortcut unavailable (error %d)", status) }
    }

    private func addQuitMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem?.button?.title = "Overlay"
        let menu = NSMenu()
        menu.addItem(
            withTitle: "Quit DesktopOverlay",
            action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem?.menu = menu
    }
}

// Relaunch in the background so Terminal can be closed.
if !CommandLine.arguments.contains("--background") {
    let task = Process()
    task.executableURL = executable
    task.arguments = ["--background"]
    task.standardInput = FileHandle.nullDevice
    task.standardOutput = FileHandle.nullDevice
    task.standardError = FileHandle.nullDevice
    do { try task.run() } catch { fatalError("Could not start: \(error)") }
    exit(0)
}

// Allow only one copy. The lock is released when the process ends.
let support = FileManager.default
    .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    .appendingPathComponent("DesktopOverlay")
try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
let lock = open(support.appendingPathComponent("instance.lock").path, O_CREAT | O_RDWR, 0o600)
guard flock(lock, LOCK_EX | LOCK_NB) == 0 else { exit(0) }

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
