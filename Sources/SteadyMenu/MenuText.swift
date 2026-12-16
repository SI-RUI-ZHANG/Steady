import Foundation

public struct MenuText: Equatable, Sendable {
    public let mode: String
    public let warning: String
    public let quit: String
    public let login: String
    public let history: String
    public let permission: String
    public let unavailable: String
    public let failed: String
    public let noPing: String

    public static let english = MenuText(
        mode: "Low Latency Mode", warning: "AirDrop may be unavailable.",
        quit: "Quit Steady", login: "Launch at Login",
        history: "Wi-Fi latency over the last 15 seconds",
        permission: "Allow Steady to pause and restore AWDL until you quit. AirDrop and Sidecar may be unavailable while Low Latency Mode is on.",
        unavailable: "AWDL is unavailable or already off. Check for another app controlling AWDL.",
        failed: "Could not control AWDL. Check the network interface before trying again.",
        noPing: "Waiting for a reply from the Wi-Fi router."
    )
    public static let simplified = MenuText(
        mode: "低延迟模式", warning: "AirDrop 可能不可用",
        quit: "退出 Steady", login: "登录时启动",
        history: "过去 15 秒的 Wi-Fi 延迟",
        permission: "允许 Steady 在本次运行期间暂停和恢复 AWDL。低延迟模式开启时，隔空投送和随航可能不可用。",
        unavailable: "AWDL 不可用或已关闭，请检查是否有其他应用正在控制 AWDL。",
        failed: "无法控制 AWDL。请检查网络接口后重试。",
        noPing: "正在等待 Wi-Fi 路由器响应。"
    )
    public static let traditional = MenuText(
        mode: "低延遲模式", warning: "AirDrop 可能無法使用",
        quit: "結束 Steady", login: "登入時啟動",
        history: "過去 15 秒的 Wi-Fi 延遲",
        permission: "允許 Steady 在本次執行期間暫停和恢復 AWDL。低延遲模式開啟時，AirDrop 和並行功能可能無法使用。",
        unavailable: "AWDL 無法使用或已關閉，請檢查是否有其他 App 正在控制 AWDL。",
        failed: "無法控制 AWDL。請檢查網路介面後再試。",
        noPing: "等待 Wi-Fi 路由器回應。"
    )

    public static func resolve(_ preferences: [String] = Locale.preferredLanguages) -> MenuText {
        guard let first = preferences.first else { return .english }
        let language = Locale.Language(identifier: first)
        guard language.languageCode?.identifier == "zh" else { return .english }
        return language.script?.identifier == "Hant" ? .traditional : .simplified
    }

    public func warningIfNeeded(enabled: Bool) -> String? {
        enabled ? warning : nil
    }
}
