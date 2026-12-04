
import AppKit
import Foundation

struct RateWindow: Decodable {
    let usedPercent: Double
    let windowDurationMins: Int?
    let resetsAt: Double?

    var remaining: Int {
        Int(max(0, min(100, 100 - usedPercent)))
    }

    var label: String {
        switch windowDurationMins {
        case 300: return "5H"
        case 10080: return "7D"
        default: return "\(windowDurationMins ?? 0)m"
        }
    }
}

struct RateLimits: Decodable {
    let primary: RateWindow?
    let secondary: RateWindow?
}

struct RPCResult: Decodable {
    let rateLimits: RateLimits
}

struct RPCResponse: Decodable {
    let id: Int
    let result: RPCResult?
}

func fetchUsage() -> RateLimits? {
    let process = Process()
    let input = Pipe()
    let output = Pipe()

    process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    process.arguments = ["codex", "app-server"]
    process.standardInput = input
    process.standardOutput = output
    process.standardError = FileHandle.nullDevice

    do {
        try process.run()

        defer {
            if process.isRunning {
                process.terminate()
            }
        }

        let requests = [
            #"{"id":1,"method":"initialize","params":{"clientInfo":{"name":"codex-meter","version":"0.1.0"}}}"#,
            #"{"method":"initialized"}"#,
            #"{"id":2,"method":"account/rateLimits/read"}"#
        ]

        for request in requests {
            try input.fileHandleForWriting.write(
                contentsOf: Data((request + "\n").utf8)
            )
        }

        var buffer = Data()
        let reader = output.fileHandleForReading

        while true {
            let byte = reader.readData(ofLength: 1)

            if byte.isEmpty { break }

            if byte.first == 10 {
                defer { buffer.removeAll() }

                if let response = try? JSONDecoder().decode(
                    RPCResponse.self, from: buffer
                ), response.id == 2 {
                    return response.result?.rateLimits
                }
            } else {
                buffer.append(byte)
            }
        }

    } catch {
        return nil
    }

    return nil
}

class CodexMeter: NSObject, NSApplicationDelegate {
    let item = NSStatusBar.system.statusItem(
        withLength: NSStatusItem.variableLength
    )

    var timer: Timer?
    var refreshing = false

    func applicationDidFinishLaunching(
        _ notification: Notification
    ) {
        item.button?.title = "Codex …"
        refresh()

        timer = Timer.scheduledTimer(
            withTimeInterval: 60,
            repeats: true
        ) { [weak self] _ in
            self?.refresh()
        }
    }

    @objc func refresh() {
        guard !refreshing else { return }
        refreshing = true

        DispatchQueue.global(qos: .utility).async {
            let limits = fetchUsage()

            DispatchQueue.main.async {
                self.refreshing = false
                self.update(limits)
            }
        }
    }

    func update(_ limits: RateLimits?) {
        let windows = [
            limits?.primary,
            limits?.secondary
        ].compactMap { $0 }

        let title = NSMutableAttributedString(string: "")

        for window in windows {
            let color: NSColor =
                window.remaining <= 15 ? .systemRed :
                window.remaining <= 35 ? .systemOrange :
                .labelColor

            title.append(NSAttributedString(
                string: "\(window.label) \(window.remaining)%  ",
                attributes: [
                    .foregroundColor: color,
                    .font: NSFont.monospacedDigitSystemFont(
                        ofSize: 16, weight: .semibold
                    )
                ]
            ))
        }

        item.button?.attributedTitle = windows.isEmpty
            ? NSAttributedString(string: "Codex ?")
            : title

        let menu = NSMenu()

        for window in windows {
            menu.addItem(withTitle:
                "\(window.label): \(window.remaining)% remaining",
                action: nil, keyEquivalent: ""
            )

            if let reset = window.resetsAt {
                let date = Date(timeIntervalSince1970: reset)
                menu.addItem(withTitle:
                    "Reset: \(date.formatted())",
                    action: nil, keyEquivalent: ""
                )
            }
        }

        if windows.isEmpty {
            menu.addItem(
                withTitle: "Usage unavailable",
                action: nil, keyEquivalent: ""
            )
        }

        menu.addItem(.separator())
        menu.addItem(
            withTitle: "Refresh Now",
            action: #selector(refresh), keyEquivalent: "r"
        ).target = self

        menu.addItem(
            withTitle: "Quit Codex Meter",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )

        item.menu = menu
    }
}

let app = NSApplication.shared
let delegate = CodexMeter()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
