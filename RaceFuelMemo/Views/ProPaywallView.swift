import SwiftUI

struct ProPaywallView: View {
    @Environment(ProStore.self) private var proStore
    @Environment(\.dismiss) private var dismiss
    let feature: ProFeature
    @State private var sampleCard: UIImage?
    @State private var showsSampleDetail = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Running Race Mate Pro", systemImage: "sparkles")
                            .font(.title2.bold()).accessibilityAddTraits(.isHeader)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("\(feature.title)はProの機能です。")
                            .font(.headline)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(feature.summary).fixedSize(horizontal: false, vertical: true)
                        Text("買い切り・一度の購入でPro機能を解放。サブスクリプションではありません。")
                            .font(.body).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    price
                    if let sampleCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Race Cardの出力例")
                                .font(.headline).accessibilityAddTraits(.isHeader)
                            Text("サンプルの計画です。画像やPDFで保存・共有できます。")
                                .font(.body).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Image(uiImage: sampleCard)
                                .resizable().scaledToFit()
                                .overlay { RoundedRectangle(cornerRadius: 4).stroke(.secondary.opacity(0.3)) }
                                .accessibilityLabel(Text("Race Cardの出力例。大会、目標、区間ペース、通過時刻などをまとめたサンプルです。"))
                                .accessibilityIdentifier("paywall.sampleRaceCard")
                            Button("出力例を拡大して見る") { showsSampleDetail = true }
                                .accessibilityIdentifier("paywall.enlargeSample")
                        }
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Text("計画のイメージ（サンプル）")
                            .font(.headline).accessibilityAddTraits(.isHeader)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("10km地点・エイド\n通過 1:00 ／ 関門まで 15分\n補給ジェル・給水をこの地点で予定")
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Proなら地点・ペース・補給を結びつけて確認し、Race Cardとして持ち出せます。サンプルは補給量やペースの推奨ではありません。")
                            .font(.body).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding().frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 16))
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Proでできること").font(.headline).accessibilityAddTraits(.isHeader)
                            .fixedSize(horizontal: false, vertical: true)
                        ForEach(ProFeature.allCases) { feature in
                            VStack(alignment: .leading, spacing: 4) {
                                Label(feature.title, systemImage: "checkmark.circle")
                                    .font(.subheadline.weight(.semibold))
                                    .accessibilityAddTraits(.isHeader)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text(feature.summary).font(.body).foregroundStyle(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    Text(
                        "無料のままでもレースの作成・保存・履歴、基本のペース・固定区間の通過計算、標準チェックリストを利用できます。保存件数に新たな制限はなく、保存済みのレースや詳細データも閲覧できます。閉じても入力中の内容は失われません。"
                    )
                    .font(.body).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                }.padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Proのご案内")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showsSampleDetail) {
                if let sampleCard {
                    NavigationStack {
                        ScrollView([.horizontal, .vertical]) {
                            Image(uiImage: sampleCard)
                                .resizable().scaledToFit().frame(width: 900)
                                .accessibilityLabel(Text("Race Cardの出力例。大会、目標、区間ペース、通過時刻などをまとめたサンプルです。"))
                        }
                        .accessibilityIdentifier("paywall.enlargedSample")
                        .navigationTitle("Race Cardの出力例")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button("閉じる") { showsSampleDetail = false }
                                    .accessibilityIdentifier("paywall.closeSample")
                            }
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    dismiss()
                } label: {
                    Text("閉じて戻る").font(.body)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .accessibilityIdentifier("paywall.close")
                .padding(.horizontal).padding(.vertical, 8)
                .background(.regularMaterial)
            }
            .task {
                sampleCard = makeSampleCard()
                if case .notLoaded = proStore.productState { await proStore.loadProduct() }
            }
        }
        .accessibilityIdentifier("paywall")
        #if DEBUG
            // UIKit sheet hosting starts from system traits rather than the preview
            // environment override used by our large-text UI fixture.
            .transformEnvironment(\.dynamicTypeSize) { size in
                if ProcessInfo.processInfo.arguments.contains("--large-ui-testing") {
                    size = .accessibility5
                }
            }
        #endif
    }

    @MainActor
    private func makeSampleCard() -> UIImage? {
        // A fixed example uses the same renderer as export, without reading or saving user data.
        let start = Date(timeIntervalSince1970: 1_810_624_400)
        let plan = RacePlan(name: String(localized: "サンプルレース"), raceDate: start, startTime: start,
                            distanceKm: 21.0975, targetHours: 2, targetMinutes: 0, gelCount: 2)
        guard let document = try? RaceCardDocument(plan: plan, pacePlanID: nil, audience: .runner),
              let renderer = try? RaceCardRenderer(document: document, format: .card) else { return nil }
        return renderer.image(page: 0, scale: 2)
    }

    @ViewBuilder
    private var price: some View {
        VStack(alignment: .leading, spacing: 8) {
            if proStore.entitlementState == .checking {
                ProgressView("購入状況を確認中")
            } else if proStore.isPro {
                Label("Proは解放済みです。閉じて機能を利用してください。", systemImage: "checkmark.seal")
                    .fixedSize(horizontal: false, vertical: true)
            }
            switch proStore.pricePresentation {
            case .loading:
                ProgressView("価格を読み込み中")
            case .available(let price):
                Text("\(price)・買い切り").font(.title3.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("paywall.price")
            case .unavailable:
                Text("価格を取得できませんでした。通信環境を確認して再試行してください。")
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("paywall.priceUnavailable")
                Button("価格を再読み込み") { Task { await proStore.loadProduct() } }
                    .accessibilityIdentifier("paywall.retry")
            }
            if !proStore.isPro {
                Button {
                    Task { await proStore.purchase() }
                } label: {
                    Text("Proを購入する").font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!proStore.canPurchase)
                .accessibilityIdentifier("paywall.purchase")
            }
            ProRestorePurchasesButton()
            ProPurchaseStatusView()
        }
    }
}

struct ProRestorePurchasesButton: View {
    @Environment(ProStore.self) private var proStore

    var body: some View {
        Button {
            Task { await proStore.restorePurchases() }
        } label: {
            Text("購入を復元する").font(.body)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 44)
        }
        .disabled(proStore.isProcessingPurchase)
        .accessibilityIdentifier("pro.restore")
    }
}

struct ProPurchaseStatusView: View {
    @Environment(ProStore.self) private var proStore

    var body: some View {
        if proStore.operationState != .idle {
            ProgressView(proStore.operationState == .purchasing ? String(localized: "購入手続き中") : String(localized: "購入を復元中"))
                .accessibilityIdentifier("pro.processing")
        } else if let feedback = proStore.purchaseFeedback {
            Text(feedback.message)
                .font(.body)
                .foregroundStyle(feedback.isError ? Color.red : Color.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("pro.purchaseFeedback")
        }
    }
}

/// One entry-point control shared by every advanced action. Never runs its
/// action until a verified entitlement is present (including during checking).
struct ProFeatureButton: View {
    @Environment(ProStore.self) private var proStore
    @State private var showsPaywall = false
    let feature: ProFeature
    let title: String
    var systemImage = "sparkles"
    var identifier: String? = nil
    let action: () -> Void

    var body: some View {
        Button {
            if proStore.canUse(feature) { action() } else { showsPaywall = true }
        } label: {
            Label { Text(LocalizedStringKey(title)) + Text(" · Pro") } icon: { Image(systemName: systemImage) }
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityIdentifier(identifier ?? "pro.\(feature.rawValue)")
        .sheet(isPresented: $showsPaywall) { ProPaywallView(feature: feature) }
    }
}

/// Also guard destinations, so direct navigation and entitlement changes while
/// an editor/output screen is open cannot leave advanced controls enabled.
private struct ProProtection: ViewModifier {
    @Environment(ProStore.self) private var proStore
    let feature: ProFeature
    func body(content: Content) -> some View {
        if proStore.canUse(feature) { content } else { ProPaywallView(feature: feature) }
    }
}

extension View {
    func proProtected(_ feature: ProFeature) -> some View {
        modifier(ProProtection(feature: feature))
    }
}

struct ProInformationButton: View {
    @Environment(ProStore.self) private var proStore
    @State private var showsPaywall = false
    var body: some View {
        Button {
            showsPaywall = true
        } label: {
            HStack {
                Image(systemName: "sparkles")
                Text(proStore.isPro ? String(localized: "Pro 解放済み") : String(localized: "Pro機能を見る"))
            }
        }
        .accessibilityIdentifier("pro.information")
        .sheet(isPresented: $showsPaywall) { ProPaywallView(feature: .raceCard) }
    }
}
