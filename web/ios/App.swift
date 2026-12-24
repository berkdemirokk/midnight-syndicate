import AVFoundation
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

final class GameController: UIViewController, WKNavigationDelegate, WKUIDelegate {
    private var web: WKWebView!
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
        web = WKWebView(frame: .zero, configuration: config)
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
