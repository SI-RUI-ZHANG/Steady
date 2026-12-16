import SwiftUI
import Network
import SystemConfiguration

struct Router: Equatable {
    let source: String
    let address: String

    static func current() -> Router? {
        guard let prefs = SCPreferencesCreate(nil, "Steady" as CFString, nil),
              let store = SCDynamicStoreCreate(nil, "Steady" as CFString, nil, nil),
              let services = SCNetworkServiceCopyAll(prefs) as? [SCNetworkService] else { return nil }
        for service in services {
            guard let interface = SCNetworkServiceGetInterface(service),
                  SCNetworkInterfaceGetInterfaceType(interface) == kSCNetworkInterfaceTypeIEEE80211,
                  let id = SCNetworkServiceGetServiceID(service),
                  let state = SCDynamicStoreCopyValue(store, "State:/Network/Service/\(id)/IPv4" as CFString) as? [String: Any],
                  let source = (state["Addresses"] as? [String])?.first,
                  let address = state["Router"] as? String,
                  let local = IPv4Address(source), let router = IPv4Address(address),
                  !router.isMulticast, router != .any, !router.isLoopback, local != router else { continue }
            return Router(source: source, address: address)
        }
        return nil
    }
}

@MainActor
final class Latency: ObservableObject {
    struct Sample {
        let time: Date
        let ms: Double
    }

    @Published private(set) var samples: [Sample] = []
    private var ping: Process?
    private var route: Router?
    private var refresh: Timer?

    func start() {
        guard refresh == nil else { return }
        connect()
        refresh = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.connect() }
        }
    }

    func stop() {
        refresh?.invalidate()
        refresh = nil
        disconnect()
    }

    private func disconnect() {
        if let ping, ping.isRunning { ping.terminate() }
        ping = nil
    }

    private func connect() {
        let next = Router.current()
        if route == next, ping?.isRunning == true { return }
        disconnect()
        if route != next { samples.removeAll(); route = next }
        guard let next else { return }
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath: "/sbin/ping")
        p.arguments = ["-n", "-i", "0.2", "-S", next.source, next.address]
        p.standardOutput = pipe
        p.standardError = FileHandle.nullDevice
        p.environment = ["LC_ALL": "C"]
        do { try p.run() } catch { return }
        ping = p
        Task { [weak self] in
            do {
                for try await line in pipe.fileHandleForReading.bytes.lines {
                    guard let self, self.ping === p else { break }
                    guard let marker = line.range(of: "time="),
                          let ms = Double(line[marker.upperBound...].prefix(while: { $0 != " " })),
                          ms.isFinite, ms >= 0 else { continue }
                    let now = Date()
                    self.samples = self.samples.suffix(100).filter { now.timeIntervalSince($0.time) < 15 }
                        + [Sample(time: now, ms: ms)]
                }
            } catch {}
        }
    }
}

struct Trace: View {
    @ObservedObject var latency: Latency
    let unavailable: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        TimelineView(.periodic(from: .now, by: reduceMotion ? 0.5 : 1.0 / 24)) { tick in
            let samples = latency.samples
            if let last = samples.last, tick.date.timeIntervalSince(last.time) < 15 {
                Canvas { context, size in
                    var path = Path()
                    var prior: CGPoint?
                    for sample in samples {
                        let age = tick.date.timeIntervalSince(sample.time)
                        let x = size.width * (1 - age / 15)
                        let y = size.height - 3 - min(sample.ms, 100) * (size.height - 6) / 100
                        let point = CGPoint(x: x, y: y)
                        if let prior, x - prior.x < size.width / 15 {
                            let mid = (prior.x + x) / 2
                            path.addCurve(to: point, control1: CGPoint(x: mid, y: prior.y), control2: CGPoint(x: mid, y: y))
                        } else {
                            path.move(to: point)
                        }
                        prior = point
                    }
                    let blue = scheme == .dark ? Color(red: 0.53, green: 0.80, blue: 1) : .blue
                    let ink = Gradient(colors: [blue.opacity(0.12), blue.opacity(0.8), blue])
                    context.stroke(path, with: .linearGradient(ink, startPoint: .zero, endPoint: CGPoint(x: size.width, y: 0)),
                                   style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
                }
                .help(String(format: "%.1f ms", last.ms))
            } else {
                Text(verbatim: "—").foregroundStyle(.secondary).help(Text(verbatim: unavailable))
            }
        }
        .onAppear { latency.start() }
        .onDisappear { latency.stop() }
    }
}
