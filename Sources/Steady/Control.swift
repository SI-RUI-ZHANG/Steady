import Darwin
import Foundation
import SystemConfiguration

enum AWDL {
    static var up: Bool? {
        var head: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&head) == 0 else { return nil }
        defer { freeifaddrs(head) }
        var cursor = head
        while let item = cursor?.pointee {
            if String(cString: item.ifa_name) == "awdl0" {
                return item.ifa_flags & UInt32(IFF_UP) != 0
            }
            cursor = item.ifa_next
        }
        return nil
    }
}

@MainActor
final class Control {
    private static weak var active: Control?
    private let directory = "/private/tmp/steady-" + UUID().uuidString
    private var fifo: String { directory + "/control" }
    private var channel: Int32 = -1
    private let process = Process()
    private var monitor: SCDynamicStore?
    private var check: Timer?
    private var target = false
    private var pending = false
    private var lastWrite = Date.distantPast
    private var deadline = Date.distantFuture
    private var closing = false
    private let update: (Bool, Bool) -> Void
    private let ended: (Bool) -> Void

    init(update: @escaping (Bool, Bool) -> Void, ended: @escaping (Bool) -> Void) {
        self.update = update
        self.ended = ended
    }

    static func script(fifo: String, owner: pid_t) -> String {
        """
        set -eu
        held=0
        release() {
          if [ "$held" = 1 ]; then /sbin/ifconfig awdl0 up; held=0; fi
        }
        trap release EXIT
        trap 'exit 1' HUP INT TERM
        [ -p '\(fifo)' ] && kill -0 \(owner) 2>/dev/null || exit 1
        while IFS= read -r op; do
          case "$op" in
            hold) held=1; /sbin/ifconfig awdl0 down ;;
            release) release ;;
            *) exit 1 ;;
          esac
        done < '\(fifo)'
        release
        """
    }

    static func authorization(_ script: String, prompt: String) -> String {
        let program = script.replacingOccurrences(of: "\"", with: "\\\"")
        return """
        try
            do shell script "\(program)" with administrator privileges with prompt "\(prompt)"
        on error number n
            if n is not -128 and n is not -60006 then error number n
        end try
        """
    }

    func start(prompt: String) throws {
        guard mkdir(directory, 0o700) == 0 else { throw CocoaError(.fileWriteUnknown) }
        guard mkfifo(fifo, 0o600) == 0 else {
            rmdir(directory)
            throw CocoaError(.fileWriteUnknown)
        }
        channel = open(fifo, O_RDWR | O_NONBLOCK | O_CLOEXEC)
        guard channel >= 0 else {
            cleanUp()
            throw CocoaError(.fileWriteUnknown)
        }
        let source = Self.authorization(Self.script(fifo: fifo, owner: getpid()), prompt: prompt)
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", source]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        process.terminationHandler = { [weak self] p in
            let ok = p.terminationStatus == 0
            Task { @MainActor in
                guard let self else { return }
                self.cleanUp()
                self.ended(ok)
            }
        }
        do { try process.run() } catch {
            cleanUp()
            throw error
        }
        Self.active = self
        let store = SCDynamicStoreCreate(nil, "Steady" as CFString, { _, _, _ in
            MainActor.assumeIsolated { Control.active?.checkState() }
        }, nil)
        if let store {
            let keys = ["State:/Network/Interface/awdl0/Link"] as CFArray
            SCDynamicStoreSetNotificationKeys(store, keys, nil)
            SCDynamicStoreSetDispatchQueue(store, .main)
            monitor = store
        }
        check = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkState() }
        }
        set(true, first: true)
    }

    func set(_ enabled: Bool, first: Bool = false) {
        guard !closing, !pending else { return }
        target = enabled
        pending = true
        deadline = Date().addingTimeInterval(first ? 120 : 5)
        update(!enabled, true)
        send()
    }

    private func send() {
        lastWrite = Date()
        let bytes = target ? "hold\n" : "release\n"
        guard bytes.withCString({ write(channel, $0, strlen($0)) }) == bytes.utf8.count else {
            stop()
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in self?.checkState() }
    }

    private func checkState() {
        guard !closing, target || pending else { return }
        guard let isUp = AWDL.up else { stop(); return }
        if isUp != target {
            if pending { pending = false; update(target, false) }
        } else if pending {
            if Date() >= deadline { stop() }
        } else if Date().timeIntervalSince(lastWrite) >= 0.2 {
            send()
        }
    }

    func stop() {
        closing = true
        cleanUp()
    }

    private func cleanUp() {
        if Self.active === self { Self.active = nil }
        check?.invalidate()
        check = nil
        if let monitor { SCDynamicStoreSetDispatchQueue(monitor, nil) }
        monitor = nil
        if channel >= 0 { close(channel); channel = -1 }
        unlink(fifo)
        rmdir(directory)
    }
}
