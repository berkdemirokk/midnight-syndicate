import AVFoundation
import StoreKit
import UIKit
import WebKit

/// Serves the bundled game (the `www` folder) at app://game/. Offline: nothing is read from the network.
final class BundleFiles: NSObject, WKURLSchemeHandler {
    private let root = Bundle.main.resourceURL!.appendingPathComponent("www", isDirectory: true).standardizedFileURL
    private static let types = [
        "html": "text/html; charset=utf-8", "js": "text/javascript", "css": "text/css", "json": "application/json",
        "webp": "image/webp", "png": "image/png", "jpg": "image/jpeg", "svg": "image/svg+xml",
        "woff2": "font/woff2", "woff": "font/woff", "mp3": "audio/mpeg", "wav": "audio/wav", "m4a": "audio/mp4",
        "wasm": "application/wasm",
    ]

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url else { return }
        let path = url.path.isEmpty || url.path == "/" ? "/index.html" : url.path
        let file = root.appendingPathComponent(path).standardizedFileURL
        guard file.path.hasPrefix(root.path + "/"), let data = try? Data(contentsOf: file, options: .mappedIfSafe) else {
            task.didReceive(HTTPURLResponse(url: url, statusCode: 404, httpVersion: "HTTP/1.1", headerFields: nil)!)
            task.didFinish()
            return
        }
        var headers = [
            "Content-Type": Self.types[file.pathExtension.lowercased()] ?? "application/octet-stream",
            "Accept-Ranges": "bytes", "Cache-Control": "no-cache",
        ]
        var status = 200
        var body = data
        // Media elements ask for byte ranges and refuse to play without a 206 answer.
        if let range = task.request.value(forHTTPHeaderField: "Range"), let r = Self.range(range, size: data.count) {
            status = 206
            body = data.subdata(in: r)
            headers["Content-Range"] = "bytes \(r.lowerBound)-\(r.upperBound - 1)/\(data.count)"
        }
        headers["Content-Length"] = String(body.count)
        task.didReceive(HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!)
        task.didReceive(body)
        task.didFinish()
    }

    // Every answer is complete before `start` returns, so there is nothing to cancel.
    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}

    private static func range(_ header: String, size: Int) -> Range<Int>? {
        guard size > 0, header.hasPrefix("bytes=") else { return nil }
        let parts = header.dropFirst(6).split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return nil }
        if parts[0].isEmpty {
            guard let n = Int(parts[1]), n > 0 else { return nil }
            return max(0, size - n)..<size
        }
        guard let from = Int(parts[0]), from >= 0, from < size else { return nil }
        let to = min(Int(parts[1]) ?? size - 1, size - 1)
        return to >= from ? from..<(to + 1) : nil
    }
}

/// Haptics for the page. Only these names do anything; everything else is ignored.
private final class Haptics {
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private let notice = UINotificationFeedbackGenerator()

    init() { [light, medium, heavy].forEach { $0.prepare() }; notice.prepare() }

    func play(_ name: String, strength: CGFloat) {
        let k = min(max(strength, 0), 1)
        switch name {
        case "tap": fire(light, 0.4)
        case "shift": fire(light, 0.7)
        case "drift": fire(light, 1)
        case "count": fire(medium, k)
        case "nitro": fire(medium, 1)
        case "hit": fire(k > 0.6 ? heavy : medium, 0.4 + 0.6 * k)
        case "win": notice.notificationOccurred(.success); notice.prepare()
        default: break
        }
    }

    private func fire(_ generator: UIImpactFeedbackGenerator, _ intensity: CGFloat) {
        generator.impactOccurred(intensity: intensity)
        generator.prepare()
    }
}

final class GameController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    private var web: WKWebView!
    private let haptics = Haptics()
    private let home = URL(string: "app://game/index.html")!

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { false }
    // The first swipe from an edge belongs to the game, not to the system.
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }

    override func loadView() {
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(BundleFiles(), forURLScheme: "app")
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.add(self, name: "se")
        config.userContentController.add(GameCenter.shared, name: "gc")
        config.userContentController.add(Store.shared, name: "iap")
        web = WKWebView(frame: .zero, configuration: config)
        GameCenter.shared.web = web
        Store.shared.web = web
        Store.shared.start()
        web.navigationDelegate = self
        web.uiDelegate = self
        web.isOpaque = false
        web.backgroundColor = UIColor(red: 7 / 255, green: 8 / 255, blue: 12 / 255, alpha: 1)
        web.allowsLinkPreview = false
        web.scrollView.isScrollEnabled = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        view = web
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        web.load(URLRequest(url: home))
        // Both notifications can arrive on any thread: deliver them on the main one.
        for name in [ProcessInfo.thermalStateDidChangeNotification, Notification.Name.NSProcessInfoPowerStateDidChange] {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.sendHeat() }
        }
    }

    /// The page asks with "ready" once it can listen; after that it hears every change.
    private func sendHeat() {
        let info = ProcessInfo.processInfo
        web.evaluateJavaScript("window.seHeat && window.seHeat(\(info.thermalState.rawValue), \(info.isLowPowerModeEnabled))")
    }

    // The controller lives as long as the app, so the content controller holding it strongly is no leak.
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "se", let body = message.body as? [String: Any], let name = body["n"] as? String else { return }
        if name == "ready" { return sendHeat() }
        if name == "review" { return askReview() }
        if name == "share", let d = body["d"] as? String { return share(d) }
        if name == "video", let d = body["d"] as? String { return shareVideo(d, type: body["t"] as? String ?? "video/mp4") }
        haptics.play(name, strength: CGFloat((body["k"] as? NSNumber)?.doubleValue ?? 1))
    }

    /// The game asks after a win it judged a good moment (src/review.ts); here: once a version, and iOS decides whether a box shows.
    private func askReview() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        guard UserDefaults.standard.string(forKey: "seReviewVersion") != version,
              let scene = view.window?.windowScene else { return }
        UserDefaults.standard.set(version, forKey: "seReviewVersion")
        SKStoreReviewController.requestReview(in: scene)
    }

    /// A photo from the game (src/photo.ts, a JPEG as base64) in the share sheet: save to Photos, Messages, social apps.
    private func share(_ base64: String) {
        guard presentedViewController == nil, let data = Data(base64Encoded: base64), let image = UIImage(data: data) else { return }
        let sheet = UIActivityViewController(activityItems: [image], applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = view
        sheet.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        present(sheet, animated: true)
    }

    /// A video of a replay (src/clip.ts, an MP4 as base64): written to a file the share sheet can hand on or save to Photos.
    /// Not yet built on a Mac: check the share sheet offers Save Video and that the file plays.
    private func shareVideo(_ base64: String, type: String) {
        guard presentedViewController == nil, let data = Data(base64Encoded: base64) else { return }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(type.contains("webm") ? "street-empire-replay.webm" : "street-empire-replay.mp4")
        do { try data.write(to: file, options: .atomic) } catch { return }
        let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        sheet.popoverPresentationController?.sourceView = view
        sheet.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        sheet.completionWithItemsHandler = { _, _, _, _ in try? FileManager.default.removeItem(at: file) }
        present(sheet, animated: true)
    }

    /// iOS can end the web process under memory pressure and leave a blank view: start the game again.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.load(URLRequest(url: home)) }

    /// Credit links open in Safari; the game itself never leaves app://.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url, url.scheme != "app", url.scheme != "about", url.scheme != "blob" else {
            return decisionHandler(.allow)
        }
        if url.scheme == "https" { UIApplication.shared.open(url) }
        decisionHandler(.cancel)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url, url.scheme == "https" { UIApplication.shared.open(url) }
        return nil
    }
}

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // .ambient: the ring/silent switch mutes the game and the player's own music keeps playing.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        application.isIdleTimerDisabled = true
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = GameController()
        window?.makeKeyAndVisible()
        return true
    }
}
