import GameKit
import UIKit
import WebKit

/// Game Center for the web game. JavaScript posts {cmd: ...} to the "gc" handler and gets events through window.__gc.
/// Nothing runs until the player opens Online: no sign-in, no network. Without the Game Center capability every call
/// ends in one "fail" event and the game carries on offline.
final class GameCenter: NSObject, WKScriptMessageHandler, GKMatchmakerViewControllerDelegate, GKMatchDelegate {
    static let shared = GameCenter()
    weak var web: WKWebView?
    private var match: GKMatch?
    private var asked = false
    private var wanted = 0
    // These must be created in App Store Connect (format: elapsed time to 1/100 s, lower is better).
    private let boards = ["coast": "se.best.coast", "beyoglu": "se.best.beyoglu", "nisantasi": "se.best.nisantasi"]

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let body = message.body as? [String: Any], let cmd = body["cmd"] as? String else { return }
        switch cmd {
        case "find":
            wanted = min(4, max(2, body["max"] as? Int ?? 4))
            signIn()
        case "send":
            guard let text = body["data"] as? String, text.count < 1200, let data = Data(base64Encoded: text) else { return }
            try? match?.sendData(toAllPlayers: data, with: (body["reliable"] as? Bool ?? true) ? .reliable : .unreliable)
        case "leave":
            wanted = 0
            match?.disconnect()
            match = nil
        case "score":
            guard GKLocalPlayer.local.isAuthenticated, let place = body["place"] as? String, let board = boards[place],
                  let cs = body["cs"] as? Int, cs > 0, cs < 360_000 else { return }
            GKLeaderboard.submitScore(cs, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [board]) { _ in }
        default:
            break
        }
    }

    private var top: UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.flatMap { $0.windows }.first { $0.isKeyWindow } ?? UIApplication.shared.delegate?.window ?? nil
        var controller = window?.rootViewController
        while let next = controller?.presentedViewController { controller = next }
        return controller
    }

    private func emit(_ event: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: event), let json = String(data: data, encoding: .utf8) else { return }
        DispatchQueue.main.async { self.web?.evaluateJavaScript("window.__gc && window.__gc(\(json))", completionHandler: nil) }
    }

    private func signIn() {
        if GKLocalPlayer.local.isAuthenticated { return search() }
        // The handler can be set only once; a second try after a refusal has to report failure itself.
        if asked { return emit(["type": "fail", "why": "signin"]) }
        asked = true
        GKLocalPlayer.local.authenticateHandler = { [weak self] controller, _ in
            guard let self = self else { return }
            if let controller = controller { self.top?.present(controller, animated: true) }
            else if GKLocalPlayer.local.isAuthenticated { if self.wanted > 0 { self.search() } }
            else { self.emit(["type": "fail", "why": "signin"]) }
        }
    }

    private func search() {
        emit(["type": "me", "me": GKLocalPlayer.local.gamePlayerID])
        let request = GKMatchRequest()
        request.minPlayers = 2
        request.maxPlayers = wanted
        guard let picker = GKMatchmakerViewController(matchRequest: request) else { return emit(["type": "fail", "why": "unavailable"]) }
        picker.matchmakerDelegate = self
        top?.present(picker, animated: true)
    }

    private func join(_ player: GKPlayer) {
        emit(["type": "join", "id": player.gamePlayerID, "name": player.displayName])
    }

    func matchmakerViewControllerWasCancelled(_ viewController: GKMatchmakerViewController) {
        viewController.dismiss(animated: true)
        emit(["type": "fail", "why": "cancel"])
    }

    func matchmakerViewController(_ viewController: GKMatchmakerViewController, didFailWithError error: Error) {
        viewController.dismiss(animated: true)
        emit(["type": "fail", "why": "unavailable"])
    }

    func matchmakerViewController(_ viewController: GKMatchmakerViewController, didFind match: GKMatch) {
        viewController.dismiss(animated: true)
        self.match = match
        match.delegate = self
        match.players.forEach(join)
    }

    func match(_ match: GKMatch, didReceive data: Data, fromRemotePlayer player: GKPlayer) {
        guard data.count < 800 else { return }
        emit(["type": "msg", "id": player.gamePlayerID, "data": data.base64EncodedString()])
    }

    func match(_ match: GKMatch, player: GKPlayer, didChange state: GKPlayerConnectionState) {
        if state == .connected { join(player) } else if state == .disconnected { emit(["type": "left", "id": player.gamePlayerID]) }
    }

    func match(_ match: GKMatch, didFailWithError error: Error?) {
        emit(["type": "fail", "why": "unavailable"])
    }
}
