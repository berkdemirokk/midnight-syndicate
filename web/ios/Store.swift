import StoreKit
import UIKit
import WebKit

/// One-time purchases for the web game (StoreKit 2, no server). JavaScript posts {cmd: load | buy | restore} to the "iap" handler and
/// gets events through window.__iap. The first five products are the ones version 1.1.0 sold, so earlier buyers get theirs back at launch;
/// rainy_night_pack and supporter_pack (1.3.0) are paints only.
/// A product App Store Connect does not offer is simply not listed. Nothing is granted without a transaction verified by the system.
@MainActor
final class Store: NSObject, WKScriptMessageHandler {
    static let shared = Store()
    weak var web: WKWebView?
    private let prefix = "com.berkdemirok.midnightsyndicate."
    private let skus = ["starter_pack", "premium_car_collection", "legendary_collection", "exclusive_paint_pack", "vip_collection", "rainy_night_pack", "supporter_pack", "bosphorus_night_pack"]
    private var products: [String: Product] = [:]
    private var updates: Task<Void, Never>?
    private var busy = false

    /// Purchases that finish outside the shop: approved by a parent, made on another device, or refunded.
    func start() {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.tellOwned()
            }
        }
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let body = message.body as? [String: Any], let cmd = body["cmd"] as? String else { return }
        let sku = body["sku"] as? String ?? ""
        switch cmd {
        case "load":
            Task { await tellOwned(); await load() }
        case "buy":
            guard !busy, let product = products[sku] else { return end("failed") }
            busy = true
            Task { await buy(product, sku: sku); busy = false }
        case "restore":
            guard !busy else { return }
            busy = true
            Task {
                do { try await AppStore.sync(); await tellOwned(); end("restored") } catch StoreKitError.userCancelled { end("cancelled") } catch { end("failed") }
                busy = false
            }
        default:
            break
        }
    }

    private func load() async {
        guard let found = try? await Product.products(for: skus.map { prefix + $0 }) else { return emit(["type": "products", "items": []]) }
        for product in found { products[String(product.id.dropFirst(prefix.count))] = product }
        emit(["type": "products", "items": products.map { ["sku": $0.key, "price": $0.value.displayPrice] }])
    }

    private func buy(_ product: Product, sku: String) async {
        do {
            switch try await product.purchase() {
            case .success(.verified(let transaction)):
                await tellOwned()
                emit(["type": "done", "sku": sku])
                await transaction.finish()
            case .userCancelled: end("cancelled")
            case .pending: end("pending")
            default: end("failed")
            }
        } catch { end("failed") }
    }

    private func tellOwned() async {
        var owned: [String] = []
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result, transaction.revocationDate == nil, transaction.productID.hasPrefix(prefix) else { continue }
            owned.append(String(transaction.productID.dropFirst(prefix.count)))
        }
        emit(["type": "owned", "skus": owned])
    }

    private func end(_ why: String) { emit(["type": "end", "why": why]) }

    private func emit(_ event: [String: Any]) {
        guard let data = try? JSONSerialization.data(withJSONObject: event), let text = String(data: data, encoding: .utf8) else { return }
        web?.evaluateJavaScript("window.__iap && window.__iap(\(text))")
    }
}
