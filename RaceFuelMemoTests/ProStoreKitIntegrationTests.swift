import StoreKit
import StoreKitTest
import XCTest

@testable import RaceFuelMemo

@MainActor
final class ProStoreKitIntegrationTests: XCTestCase {
    func testLocalProductPurchaseRestartAndRefund() async throws {
        // The dedicated plan bounds the whole test, including non-returning StoreKit calls.
        let cloud = ProcessInfo.processInfo.environment["RRM_CLOUD_REFUND"] == "1"
        func checkpoint(_ stage: String) {
            if cloud { NSLog("[RRMCloudRefund] %@", stage) }
        }
        if cloud {
            #if targetEnvironment(simulator)
            guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil,
                  !ProcessInfo.processInfo.arguments.contains("--ui-testing") else {
                return XCTFail("Expected a unit-test host with automatic StoreKit startup disabled")
            }
            let language = Bundle.main.preferredLocalizations.first ?? "unknown"
            let region = Locale.current.region?.identifier ?? "unknown"
            checkpoint("host \(language)-\(region), XCTest allowance \(executionTimeAllowance)s")
            guard language == "ja", region == "JP" else { return XCTFail("Expected ja-JP") }
            #else
            return XCTFail("RRMCloudRefund requires a simulator")
            #endif
        }
        checkpoint("configure bundled RunningRaceMate.storekit")
        let url = try XCTUnwrap(Bundle(for: Self.self).url(
            forResource: "RunningRaceMate", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        defer {
            checkpoint("clear local transactions")
            session.clearTransactions()
        }

        if cloud {
            guard session.disableDialogs, !session.askToBuyEnabled, session.allTransactions().isEmpty else {
                return XCTFail("Expected a clean local StoreKit session without Ask to Buy")
            }
        }
        let transactionID: UInt
        do {
            print("ProStoreKit test: loading local product and initial entitlements")
            let store = ProStore()
            checkpoint("start and load local product")
            await store.start()
            guard case .loaded(let product) = store.productState else {
                return XCTFail("Local StoreKit configuration must return the Pro product")
            }
            XCTAssertEqual(product.id, ProProductID.lifetime)
            XCTAssertEqual(product.type, .nonConsumable)
            XCTAssertFalse(product.displayPrice.isEmpty)
            XCTAssertEqual(store.pricePresentation, .available(product.displayPrice))
            checkpoint("initial entitlement")
            try await eventually("initial entitlement") { store.entitlementState == .notPurchased }

            // Exercise the production Product.purchase() adapter and Store handler.
            checkpoint("local purchase")
            await store.purchase()
            print("ProStoreKit test: waiting for verified purchase entitlement")
            checkpoint("refresh purchased entitlement")
            try await eventually("purchased entitlement") {
                await store.refreshEntitlements()
                return store.isPro
            }
            XCTAssertEqual(store.purchaseFeedback, .purchased)
            XCTAssertEqual(store.operationState, .idle)
            var unfinishedProTransactions = 0
            checkpoint("enumerate unfinished transactions")
            for await result in Transaction.unfinished where result.unsafePayloadValue.productID == ProProductID.lifetime {
                unfinishedProTransactions += 1
            }
            XCTAssertEqual(unfinishedProTransactions, 0)
            checkpoint("read local transaction")
            let transaction = try XCTUnwrap(session.allTransactions().first)
            transactionID = UInt(transaction.identifier)
            print("ProStoreKit test: purchase verified and finished")
        }

        // Dispose the original Store before recreating it, like an actual app restart.
        let restarted = ProStore()
        print("ProStoreKit test: recreating Store")
        checkpoint("start recreated store")
        await restarted.start()
        checkpoint("restart entitlement")
        try await eventually("restart entitlement") { restarted.isPro }
        XCTAssertTrue(restarted.isPro)
        checkpoint("restore")
        await restarted.restorePurchases()
        XCTAssertEqual(restarted.purchaseFeedback, .restored)

        checkpoint("request local refund")
        try session.refundTransaction(identifier: transactionID)
        print("ProStoreKit test: waiting for refund notification")
        checkpoint("refund notification")
        try await eventually("refund update") { !restarted.isPro }
        XCTAssertNil(restarted.purchaseFeedback)
        let afterRefund = ProStore()
        checkpoint("refresh after refund")
        await afterRefund.refreshEntitlements()
        checkpoint("refunded entitlement")
        try await eventually("refunded entitlement") { afterRefund.entitlementState == .notPurchased }
        XCTAssertFalse(afterRefund.isPro)
    }

    func testAskToBuyRemainsLockedUntilApprovalUpdate() async throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "RunningRaceMate", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: url)
        session.resetToDefaultState()
        session.disableDialogs = true
        session.clearTransactions()
        session.askToBuyEnabled = true
        defer { session.clearTransactions() }

        let store = ProStore()
        await store.start()
        await store.purchase()
        XCTAssertEqual(store.purchaseFeedback, .pending)
        XCTAssertEqual(store.operationState, .idle)
        XCTAssertFalse(store.isPro)
        let pending = try XCTUnwrap(session.allTransactions().first)
        try session.approveAskToBuyTransaction(identifier: UInt(pending.identifier))
        try await eventually("approval grants Pro") { store.isPro && store.purchaseFeedback == .purchased }
        let restarted = ProStore()
        await restarted.start()
        XCTAssertTrue(restarted.isPro)
    }

    private func eventually(_ context: String, _ predicate: () async -> Bool) async throws {
        let deadline = Date().addingTimeInterval(15)
        repeat {
            if await predicate() { return }
            try await Task.sleep(for: .milliseconds(50))
        } while Date() < deadline
        XCTFail("StoreKit state did not update: \(context)")
        throw URLError(.timedOut)
    }
}
