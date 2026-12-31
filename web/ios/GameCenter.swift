import GameKit
import UIKit
import WebKit

/// Game Center for the web game. JavaScript posts {cmd: ...} to the "gc" handler and gets events through window.__gc.
/// Nothing runs until the player opens Online or the ranking: no sign-in, no network. Someone who has been online before
/// is signed in quietly at launch ("resume"), so that a friend's invitation can arrive. Without the Game Center capability
/// every call ends in one "fail" or "offline" answer and the game carries on. The waiting room is the page's own.
final class GameCenter: NSObject, WKScriptMessageHandler, GKMatchmakerViewControllerDelegate, GKMatchDelegate, GKLocalPlayerListener {
    static let shared = GameCenter()
    weak var web: WKWebView?
    private var match: GKMatch?
    private var wanted = 0
    /// Goes up whenever a search is dropped, so that a late answer is ignored.
    private var search = 0
    private var invite: GKInvite?
    private var asked = false
    private var answered = false
    /// The sign-in sheet is only ever shown once the player has asked for something that needs it.
    private var quiet = true
    private var sheet: UIViewController?
    private var waiting: [(Bool) -> Void] = []
    // These must be created in App Store Connect (format: elapsed time to 1/100 s, lower is better).
    // coast, balat, beyoglu, nisantasi, galata and bagdat were rebuilt to new laps (src/race/place.ts MAP_REV): their times go to new boards, the old ones keep the old laps
    private let boards = ["coast": "se.best.coast2", "beyoglu": "se.best.beyoglu2", "nisantasi": "se.best.nisantasi2",
                          "galata": "se.best.galata2", "bagdat": "se.best.bagdat2", "yildirim": "se.best.yildirim2",
                          "balat": "se.best.balat2", "uludag": "se.best.uludag", "tokyo": "se.best.tokyo2", "napoli": "se.best.napoli2", "como": "se.best.como2", "roma": "se.best.roma2", "osaka": "se.best.osaka2",
        "kyoto": "se.best.kyoto2", "izmir": "se.best.izmir2", "ankara": "se.best.ankara2",
                          // the weekly trial: a recurring leaderboard that starts on a Monday 00:00 UTC and resets every 7 days
                          "weekly": "se.weekly",
                          // from week 2027-W02 the trial draws from every road and car, so its times go to a board of their own
                          "weekly2": "se.weekly2"]

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let body = message.body as? [String: Any], let cmd = body["cmd"] as? String else { return }
        switch cmd {
        case "resume":
            signIn(quietly: true) { _ in }
        case "find":
            wanted = min(4, max(2, body["max"] as? Int ?? 4))
            signIn { [weak self] ok in
                guard let self = self, self.wanted > 0 else { return }
                if ok { self.start() } else { self.emit(["type": "fail", "why": "signin"]) }
            }
        case "invite":
            guard GKLocalPlayer.local.isAuthenticated else { return }
            invitePicker()
        case "finish":
            if let match = match { GKMatchmaker.shared().finishMatchmaking(for: match) }
        case "send":
            guard let text = body["data"] as? String, text.count < 1200, let data = Data(base64Encoded: text) else { return }
            try? match?.sendData(toAllPlayers: data, with: (body["reliable"] as? Bool ?? true) ? .reliable : .unreliable)
        case "leave":
            wanted = 0
            search += 1
            GKMatchmaker.shared().cancel()
            match?.delegate = nil
            match?.disconnect()
            match = nil
        case "activity":
            guard GKLocalPlayer.local.isAuthenticated else { return }
            GKMatchmaker.shared().queryActivity { [weak self] count, error in
                if error == nil { self?.emit(["type": "activity", "n": count]) }
            }
        case "board":
            guard let place = body["place"] as? String, let id = boards[place], let scope = body["scope"] as? String,
                  scope == "world" || scope == "friends" else { return }
            signIn { [weak self] ok in
                if ok { self?.load(place: place, id: id, scope: scope) } else { self?.answer(place, scope, "signin", []) }
            }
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

    /// The handler can be set only once; everyone who asks before it answers waits in line.
    private func signIn(quietly: Bool = false, _ done: @escaping (Bool) -> Void) {
        if GKLocalPlayer.local.isAuthenticated { return done(true) }
        if answered { return done(false) }
        waiting.append(done)
        if !quietly { quiet = false }
        if !quiet, let held = sheet { sheet = nil; top?.present(held, animated: true); return }
        if asked { return }
        asked = true
        GKLocalPlayer.local.authenticateHandler = { [weak self] controller, _ in
            guard let self = self else { return }
            if let controller = controller {
                if self.quiet { self.sheet = controller } else { self.top?.present(controller, animated: true) }
                return
            }
            let ok = GKLocalPlayer.local.isAuthenticated
            self.answered = true
            if ok { GKLocalPlayer.local.unregisterAllListeners(); GKLocalPlayer.local.register(self) }
            let line = self.waiting
            self.waiting = []
            line.forEach { $0(ok) }
        }
    }

    // MARK: - Finding players

    private var request: GKMatchRequest {
        let request = GKMatchRequest()
        request.minPlayers = 2
        request.maxPlayers = max(2, wanted)
        // Only the same rules meet: raise this whenever roads or messages change. 1.2.0 has no group and knows three roads.
        request.playerGroup = 152
        return request
    }

    private func start() {
        let me = GKLocalPlayer.local
        emit(["type": "me", "me": me.gamePlayerID, "name": me.displayName])
        photo(me)
        if let invite = invite {
            self.invite = nil
            guard let picker = GKMatchmakerViewController(invite: invite) else { return emit(["type": "fail", "why": "unavailable"]) }
            picker.matchmakerDelegate = self
            top?.present(picker, animated: true)
            return
        }
        search += 1
        let now = search
        GKMatchmaker.shared().findMatch(for: request) { [weak self] found, _ in
            DispatchQueue.main.async {
                guard let self = self, now == self.search else { found?.disconnect(); return }
                guard let found = found else { return self.emit(["type": "fail", "why": "unavailable"]) }
                self.adopt(found)
            }
        }
    }

    private func adopt(_ found: GKMatch) {
        match = found
        found.delegate = self
        found.players.forEach(join)
        // Two are enough to show the room; keep looking for the rest until the race starts.
        if found.players.count + 1 < wanted { GKMatchmaker.shared().addPlayers(to: found, matchRequest: request, completionHandler: nil) }
    }

    /// Apple's sheet, only for inviting friends.
    private func invitePicker() {
        guard let picker = GKMatchmakerViewController(matchRequest: request) else { return }
        search += 1
        GKMatchmaker.shared().cancel()
        picker.matchmakingMode = .inviteOnly
        picker.matchmakerDelegate = self
        if let match = match { picker.addPlayers(to: match) }
        top?.present(picker, animated: true)
    }

    private func join(_ player: GKPlayer) {
        emit(["type": "join", "id": player.gamePlayerID, "name": player.displayName])
        photo(player)
    }

    /// Faces reach the page as small JPEGs; without one it draws initials.
    private func photo(_ player: GKPlayer) {
        let id = player.gamePlayerID
        player.loadPhoto(for: .small) { [weak self] image, _ in
            guard let image = image else { return }
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let box = CGRect(x: 0, y: 0, width: 64, height: 64)
            let data = UIGraphicsImageRenderer(size: box.size, format: format).jpegData(withCompressionQuality: 0.7) { _ in image.draw(in: box) }
            self?.emit(["type": "avatar", "id": id, "data": data.base64EncodedString()])
        }
    }

    func player(_ player: GKPlayer, didAccept invite: GKInvite) {
        self.invite = invite
        emit(["type": "invited"])
    }

    func matchmakerViewControllerWasCancelled(_ viewController: GKMatchmakerViewController) {
        viewController.dismiss(animated: true)
        // Back in our own room: search again if nobody was there yet.
        if match == nil && wanted > 0 { start() }
    }

    func matchmakerViewController(_ viewController: GKMatchmakerViewController, didFailWithError error: Error) {
        viewController.dismiss(animated: true)
        emit(["type": "fail", "why": "unavailable"])
    }

    func matchmakerViewController(_ viewController: GKMatchmakerViewController, didFind match: GKMatch) {
        viewController.dismiss(animated: true)
        adopt(match)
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

    // MARK: - Ranking

    private func answer(_ place: String, _ scope: String, _ state: String, _ rows: [[String: Any]]) {
        emit(["type": "board", "place": place, "scope": scope, "state": state, "rows": rows])
    }

    private func row(_ entry: GKLeaderboard.Entry) -> [String: Any] {
        ["rank": entry.rank, "cs": entry.score, "id": entry.player.gamePlayerID, "name": entry.player.displayName,
         "me": entry.player.gamePlayerID == GKLocalPlayer.local.gamePlayerID]
    }

    /// The first 25, and the player's own place with two neighbours on each side when it is further down.
    private func load(place: String, id: String, scope: String) {
        let who: GKLeaderboard.PlayerScope = scope == "friends" ? .friendsOnly : .global
        GKLeaderboard.loadLeaderboards(IDs: [id]) { [weak self] found, _ in
            guard let self = self else { return }
            guard let board = found?.first else { return self.answer(place, scope, "offline", []) }
            board.loadEntries(for: who, timeScope: .allTime, range: NSRange(location: 1, length: 25)) { local, entries, _, error in
                if error != nil { return self.answer(place, scope, "offline", []) }
                let first = entries ?? []
                first.forEach { self.photo($0.player) }
                let rows = first.map(self.row)
                guard let mine = local, mine.rank > 25 else { return self.answer(place, scope, "ok", rows) }
                let from = max(26, mine.rank - 2)
                board.loadEntries(for: who, timeScope: .allTime, range: NSRange(location: from, length: mine.rank + 3 - from)) { _, near, _, _ in
                    self.answer(place, scope, "ok", rows + (near ?? [mine]).map(self.row))
                }
            }
        }
    }
}
