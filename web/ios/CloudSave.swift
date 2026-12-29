import Foundation
import WebKit

/// The career save in iCloud key-value storage (up to 1 MB, synced by iOS), for src/cloud.ts.
/// Needs the iCloud capability with key-value storage on the app ID and the
/// com.apple.developer.ubiquity-kvstore-identifier entitlement (project.yml); without them the store stays on this phone.
final class CloudSave: NSObject, WKScriptMessageHandler {
    static let shared = CloudSave()
    weak var web: WKWebView?
    private let kv = NSUbiquitousKeyValueStore.default
    private let key = "se.save"

    func start(_ web: WKWebView) {
        self.web = web
        kv.synchronize()
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let body = message.body as? [String: Any], let cmd = body["cmd"] as? String else { return }
        switch cmd {
        case "get":
            kv.synchronize()
            let text = kv.string(forKey: key)
            let json: String
            if let text, let data = try? JSONSerialization.data(withJSONObject: [text]), let arr = String(data: data, encoding: .utf8) {
                json = String(arr.dropFirst().dropLast()) // the save as one JS string literal
            } else { json = "null" }
            web?.evaluateJavaScript("window.seCloud && window.seCloud(\(json))")
        case "put":
            guard let save = body["save"] as? String, save.utf8.count < 900_000 else { return }
            kv.set(save, forKey: key)
        default:
            break
        }
    }
}
