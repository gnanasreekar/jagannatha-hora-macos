import Cocoa

/// macOS launcher for Jagannatha Hora.
/// Sets up a persistent user-writable runtime/prefix under Application Support,
/// handles Finder `.jhd` file associations, and runs the bundled Wine runtime.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var pendingFiles: [String] = []
    private var hasStarted = false
    private var activeCount = 0
    private var splashWindow: NSWindow?
    private let workQueue = DispatchQueue(label: "org.vedicastrologer.jhora.launcher", qos: .userInitiated)
    private let fm = FileManager.default

    private var resourcePath: String { Bundle.main.resourcePath ?? "" }
    private var wineDir: String { (resourcePath as NSString).appendingPathComponent("wine") }
    private var wineBinDir: String { (wineDir as NSString).appendingPathComponent("bin") }
    private var wineExec: String { (wineBinDir as NSString).appendingPathComponent("wine") }
    private var winebootExec: String { (wineBinDir as NSString).appendingPathComponent("wineboot") }

    private var supportDir: String {
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!.path
        return (base as NSString).appendingPathComponent("Jagannatha Hora")
    }

    private var winePrefixDir: String { (supportDir as NSString).appendingPathComponent("wineprefix") }
    private var runtimeDir: String { (supportDir as NSString).appendingPathComponent("runtime") }

    private func wineEnv() -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        env["WINEPREFIX"] = winePrefixDir
        env["WINEDEBUG"] = "-all"
        // Suppress Mono and Gecko download prompts since JHora is native Win32/MFC.
        env["WINEDLLOVERRIDES"] = "mscoree=d;mshtml=d"
        env["PATH"] = "\(wineBinDir):/usr/bin:/bin:/usr/sbin:/sbin"
        return env
    }

    // MARK: - NSApplicationDelegate

    func application(_ sender: NSApplication, openFile filename: String) -> Bool {
        handleOpenFiles([filename])
        return true
    }

    func application(_ sender: NSApplication, openFiles filenames: [String]) {
        handleOpenFiles(filenames)
        sender.reply(toOpenOrPrint: .success)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        activateRunningWineApp()
        return false
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        hasStarted = true
        let cliFiles = CommandLine.arguments.dropFirst().filter { !$0.hasPrefix("-") }
        var filesToOpen = pendingFiles
        for file in cliFiles where !filesToOpen.contains(file) {
            filesToOpen.append(file)
        }
        pendingFiles.removeAll()

        let systemReg = (winePrefixDir as NSString).appendingPathComponent("system.reg")
        let needsInit = !fm.fileExists(atPath: systemReg)
        if needsInit {
            showSplash(message: "Initializing Jagannatha Hora…\nSetting up runtime environment (first launch only).")
        }

        workQueue.async { [weak self] in
            guard let self = self else { return }
            do {
                try self.ensureRosettaAvailableIfNeeded()
                try self.prepareWorkspace()
                if needsInit {
                    try self.initializeWinePrefix()
                }
                DispatchQueue.main.async { self.closeSplash() }
                self.launchJhora(files: filesToOpen)
            } catch {
                DispatchQueue.main.async {
                    self.closeSplash()
                    self.showErrorAlert(title: "Failed to Start Jagannatha Hora", message: error.localizedDescription)
                    NSApp.terminate(nil)
                }
            }
        }
    }

    // MARK: - File Handling & Activation

    private func handleOpenFiles(_ files: [String]) {
        let validFiles = files.filter { !$0.hasPrefix("-") }
        guard !validFiles.isEmpty else { return }
        if !hasStarted {
            pendingFiles.append(contentsOf: validFiles)
        } else {
            workQueue.async { [weak self] in
                self?.launchJhora(files: validFiles)
            }
        }
    }

    private func activateRunningWineApp() {
        let wineBinPrefix = wineDir
        for app in NSWorkspace.shared.runningApplications {
            if let url = app.executableURL?.path, url.hasPrefix(wineBinPrefix) {
                app.activate(options: .activateIgnoringOtherApps)
                return
            }
        }
    }

    // MARK: - Workspace Setup

    private func ensureRosettaAvailableIfNeeded() throws {
        var arm64: Int32 = 0
        var size = MemoryLayout<Int32>.size
        if sysctlbyname("hw.optional.arm64", &arm64, &size, nil, 0) == 0 && arm64 == 1 {
            let probe = Process()
            probe.executableURL = URL(fileURLWithPath: "/usr/bin/arch")
            probe.arguments = ["-x86_64", "/usr/bin/true"]
            probe.standardOutput = FileHandle.nullDevice
            probe.standardError = FileHandle.nullDevice
            do {
                try probe.run()
                probe.waitUntilExit()
                if probe.terminationStatus == 0 { return }
            } catch {}
            throw NSError(domain: "JHora", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "Rosetta 2 is required to run Jagannatha Hora on Apple Silicon Macs.\n\nOpen Terminal and run:\nsoftwareupdate --install-rosetta --agree-to-license"
            ])
        }
    }

    private func prepareWorkspace() throws {
        let bundledJhora = (resourcePath as NSString).appendingPathComponent("jhora")
        let runtimeBin = (runtimeDir as NSString).appendingPathComponent("bin")
        let runtimeData = (runtimeDir as NSString).appendingPathComponent("data")
        let runtimeJhcore = (runtimeDir as NSString).appendingPathComponent("jhcore")

        try fm.createDirectory(atPath: supportDir, withIntermediateDirectories: true)
        try fm.createDirectory(atPath: runtimeBin, withIntermediateDirectories: true)
        try fm.createDirectory(atPath: runtimeData, withIntermediateDirectories: true)
        try fm.createDirectory(atPath: runtimeJhcore, withIntermediateDirectories: true)

        try syncDirectory(
            from: (bundledJhora as NSString).appendingPathComponent("bin"),
            to: runtimeBin,
            overwriteChanged: true
        )

        let bundledData = (bundledJhora as NSString).appendingPathComponent("data")
        if fm.fileExists(atPath: bundledData) {
            try syncDirectory(from: bundledData, to: runtimeData, overwriteChanged: false)
        }

        // Symlink read-only ephemeris & atlas directories to the current bundle location
        // so moving the .app to /Applications never breaks paths.
        let bundledJhcore = (bundledJhora as NSString).appendingPathComponent("jhcore")
        for sub in ["ephe", "atlas"] {
            try ensureSymlink(
                at: (runtimeJhcore as NSString).appendingPathComponent(sub),
                pointingTo: (bundledJhcore as NSString).appendingPathComponent(sub)
            )
        }
    }

    private func syncDirectory(from srcDir: String, to dstDir: String, overwriteChanged: Bool) throws {
        for item in try fm.contentsOfDirectory(atPath: srcDir) {
            let src = (srcDir as NSString).appendingPathComponent(item)
            let dst = (dstDir as NSString).appendingPathComponent(item)
            let exists = fm.fileExists(atPath: dst)

            if !exists {
                try fm.copyItem(atPath: src, toPath: dst)
                continue
            }
            guard overwriteChanged else { continue }

            let sSize = (try? fm.attributesOfItem(atPath: src)[.size] as? UInt64) ?? 0
            let dSize = (try? fm.attributesOfItem(atPath: dst)[.size] as? UInt64) ?? 1
            if sSize != dSize {
                try fm.removeItem(atPath: dst)
                try fm.copyItem(atPath: src, toPath: dst)
            }
        }
    }

    private func ensureSymlink(at linkPath: String, pointingTo target: String) throws {
        if let existing = try? fm.destinationOfSymbolicLink(atPath: linkPath), existing == target {
            return
        }
        if fm.fileExists(atPath: linkPath) || (try? fm.attributesOfItem(atPath: linkPath)) != nil {
            try fm.removeItem(atPath: linkPath)
        }
        try fm.createSymbolicLink(atPath: linkPath, withDestinationPath: target)
    }

    private func initializeWinePrefix() throws {
        let bootProc = Process()
        bootProc.executableURL = URL(fileURLWithPath: winebootExec)
        bootProc.arguments = ["--init"]
        bootProc.environment = wineEnv()
        bootProc.standardOutput = FileHandle.nullDevice
        bootProc.standardError = FileHandle.nullDevice
        try bootProc.run()
        bootProc.waitUntilExit()
        if bootProc.terminationStatus != 0 {
            throw NSError(domain: "JHora", code: 3, userInfo: [
                NSLocalizedDescriptionKey: "Failed to initialize the Wine environment (exit code \(bootProc.terminationStatus))."
            ])
        }
    }

    private func toWindowsPath(_ posixPath: String) -> String {
        let standard = (posixPath as NSString).standardizingPath
        return "Z:" + standard.replacingOccurrences(of: "/", with: "\\")
    }

    private func launchJhora(files: [String]) {
        let runtimeBin = (runtimeDir as NSString).appendingPathComponent("bin")
        let jhoraExe = (runtimeBin as NSString).appendingPathComponent("jhora.exe")

        var args = [jhoraExe]
        for file in files where fm.fileExists(atPath: file) {
            args.append(toWindowsPath(file))
        }

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: wineExec)
        proc.arguments = args
        proc.currentDirectoryURL = URL(fileURLWithPath: runtimeBin)
        proc.environment = wineEnv()
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice

        DispatchQueue.main.async { self.activeCount += 1 }

        proc.terminationHandler = { [weak self] _ in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.activeCount -= 1
                if self.activeCount <= 0 {
                    NSApp.terminate(nil)
                }
            }
        }

        do {
            try proc.run()
        } catch {
            DispatchQueue.main.async {
                self.activeCount -= 1
                self.showErrorAlert(title: "Could not launch Jagannatha Hora", message: error.localizedDescription)
                if self.activeCount <= 0 {
                    NSApp.terminate(nil)
                }
            }
        }
    }

    // MARK: - UI Helpers

    private func showSplash(message: String) {
        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 130),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        win.title = "Jagannatha Hora"
        win.center()
        win.isReleasedWhenClosed = false
        win.level = .floating

        let content = NSView(frame: win.contentView!.bounds)
        let spinner = NSProgressIndicator(frame: NSRect(x: 28, y: 49, width: 32, height: 32))
        spinner.style = .spinning
        spinner.startAnimation(nil)
        content.addSubview(spinner)

        let label = NSTextField(wrappingLabelWithString: message)
        label.frame = NSRect(x: 76, y: 36, width: 320, height: 58)
        label.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        content.addSubview(label)

        win.contentView = content
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        self.splashWindow = win
    }

    private func closeSplash() {
        splashWindow?.close()
        splashWindow = nil
    }

    private func showErrorAlert(title: String, message: String) {
        let alert = NSAlert()
        alert.alertStyle = .critical
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
