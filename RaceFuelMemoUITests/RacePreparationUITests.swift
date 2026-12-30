import XCTest

final class RacePreparationUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = [
            "--ui-testing", "--reset-ui-testing", "-AppleLanguages", "(ja)", "-AppleLocale",
            "ja_JP", "--pro-ui-testing",
        ]
    }

    private func tap(_ element: XCUIElement) {
        _ = element.waitForExistence(timeout: 3)
        if element.exists && (element.label == "キャンセル" || element.label == "保存") {
            XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "hittable == true"), object: element)], timeout: 10), .completed)
        }
        for attempt in 0..<40 {
            if element.exists && element.isHittable { break }
            // Exclude the keyboard's short horizontal candidate scroll view.
            // Only use a visible content surface (not the screen behind a sheet).
            let scroll = app.scrollViews.allElementsBoundByIndex
                .filter { $0.frame.height > 150 && $0.isHittable }
                .max { $0.frame.height < $1.frame.height }
                ?? app.collectionViews.allElementsBoundByIndex
                    .filter { $0.frame.height > 150 && $0.isHittable }
                    .max { $0.frame.height < $1.frame.height }
                ?? app.collectionViews.firstMatch
            let above = element.exists && !element.frame.isEmpty
                ? element.frame.midY < scroll.frame.midY : attempt >= 20
            let keyboard = app.keyboards.firstMatch
            let visibleBottom = keyboard.exists && !keyboard.frame.isEmpty
                ? min(scroll.frame.maxY, keyboard.frame.minY) : scroll.frame.maxY
            let visibleHeight = max(50, visibleBottom - scroll.frame.minY)
            let origin = scroll.coordinate(withNormalizedOffset: .zero)
            // The scroll view's accessibility frame can extend behind the
            // keyboard. Keep both ends of the gesture in visible app content.
            origin.withOffset(CGVector(dx: scroll.frame.width * 0.97,
                                       dy: visibleHeight * (above ? 0.2 : 0.8)))
                .press(
                    forDuration: 0.05,
                    thenDragTo: origin.withOffset(CGVector(dx: scroll.frame.width * 0.97,
                                                          dy: visibleHeight * (above ? 0.8 : 0.2)))
                )
        }
        XCTAssertTrue(element.exists)
        XCTAssertTrue(element.isHittable)
        XCTAssertTrue(
            NSPredicate(format: "enabled == true").evaluate(with: element)
                || XCTWaiter.wait(
                    for: [
                        XCTNSPredicateExpectation(
                            predicate: NSPredicate(format: "enabled == true"), object: element)
                    ], timeout: 10) == .completed
        )
        if element.elementType == .switch {
            // A SwiftUI Toggle's accessibility frame can include its entire
            // label row. Hit the native switch at the trailing edge, not the label.
            element.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5))
                .withOffset(CGVector(dx: -20, dy: 0)).tap()
        } else {
            element.tap()
        }
    }

    private func screenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func openReview(english: Bool = false) {
        if english {
            app.launchArguments = app.launchArguments.map {
                $0 == "(ja)" ? "(en)" : ($0 == "ja_JP" ? "en_US" : $0)
            }
        }
        app.launchArguments += ["--preparation-fixture", "--recap-fixture"]
        app.launch()
        tap(app.staticTexts["Warning race"])
        enterReview(english: english)
    }

    private func enterReview(english: Bool) {
        tap(app.buttons[english ? "Record problems and actual fueling" : "問題と実際の補給を記録"])
        XCTAssertTrue(app.navigationBars[english ? "Fueling review" : "補給の振り返り"].waitForExistence(timeout: 10))
    }

    private func openRecap() {
        openReview()
        tap(app.buttons["recap.preview"])
    }

    func testRecapFreeReviewRemainsAvailable() {
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        openRecap()
        tap(app.buttons["paywall.close"])
        XCTAssertFalse(app.images["recap.image"].exists)
        tap(app.buttons["問題を追加"])
        XCTAssertTrue(app.textFields["例：足攣り、失速"].waitForExistence(timeout: 5))
    }

    func testFreeReviewDeleteAndSave() {
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        openReview()
        tap(app.buttons["問題を追加"])
        let distance = app.cells.containing(.button, identifier: "問題を削除").textFields["未入力"]
        tap(distance)
        distance.typeText("9999")
        let save = app.buttons["保存"]
        XCTAssertFalse(save.isEnabled)
        let problem = app.buttons["問題を削除"]
        tap(problem)
        XCTAssertTrue(problem.waitForNonExistence(timeout: 5))
        let water = app.textFields.matching(NSPredicate(format: "value == %@", "Water")).firstMatch
        XCTAssertTrue(water.exists)
        tap(save)
        enterReview(english: false)
        XCTAssertTrue(water.waitForExistence(timeout: 5))
        XCTAssertFalse(problem.exists)
        tap(app.buttons["補給を削除"])
        tap(save)
        enterReview(english: false)
        XCTAssertFalse(water.exists)
        XCTAssertFalse(app.buttons["補給を削除"].exists)
    }

    func testReviewDeletePreviewAndCancelEnglish() {
        openReview(english: true)
        tap(app.buttons["Add problem"])
        tap(app.buttons["Delete problem"])
        tap(app.buttons["Delete fueling entry"])
        tap(app.buttons["recap.preview"])
        let empty = "Enter a detail or distance for a fueling entry or race issue to create a card."
        XCTAssertTrue(app.staticTexts[empty].waitForExistence(timeout: 10))
        tap(app.navigationBars["Race recap"].buttons.firstMatch)
        tap(app.buttons["Cancel"])
        enterReview(english: true)
        let water = app.textFields.matching(NSPredicate(format: "value == %@", "Water")).firstMatch
        XCTAssertTrue(water.waitForExistence(timeout: 5))
    }

    func testRecapProPreviewAndFiles() {
        openRecap()
        let image = app.images["recap.image"]
        XCTAssertTrue(image.waitForExistence(timeout: 10))
        XCTAssertTrue(image.label.contains("Water"))
        XCTAssertFalse(image.label.contains("Private memo"))
        tap(app.buttons["recap.save"])
        // The system picker can use a close icon instead of a localized Cancel button.
        // Verify the exported filename or a Files destination without writing to it.
        let destination = app.descendants(matching: .any).matching(NSPredicate(
            format: "label BEGINSWITH %@ OR value BEGINSWITH %@ OR label IN %@",
            "RaceRecap", "RaceRecap", ["このiPhone内", "On My iPhone", "iCloud Drive", "ブラウズ", "Browse"]
        )).firstMatch
        XCTAssertTrue(destination.waitForExistence(timeout: 20), app.debugDescription)
    }

    func testRecapDraftCancelJapanese() { checkDraft(english: false, export: false) }

    func testRecapDraftCancelEnglish() { checkDraft(english: true, export: false) }

    #if targetEnvironment(simulator)
    func testRecapLocalExport() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["RECAP_DISPOSABLE"] == "1")
        checkDraft(english: true, export: true)
    }
    #endif

    private func checkDraft(english: Bool, export: Bool) {
        openReview(english: english)
        let field = app.textFields.matching(NSPredicate(format: "value == %@", "Water")).firstMatch
        tap(field)
        field.typeText(" 7824")
        tap(app.buttons["recap.preview"])
        let image = app.images["recap.image"]
        XCTAssertTrue(image.waitForExistence(timeout: 10))
        XCTAssertTrue(image.label.contains(english ? "Race recap" : "レースの振り返り"))
        XCTAssertTrue(image.label.contains("7824"))
        XCTAssertFalse(image.label.contains("Private memo"))
        if export {
            // Only run on a disposable simulator. Never confirm an unknown provider.
            tap(app.buttons["recap.save"])
            // The remote picker can appear before its provider hierarchy is populated.
            // A picker alone never authorizes a write.
            let barID = "FullDocumentManagerViewControllerNavigationBar"
            let picker = app.navigationBars.matching(identifier: barID).firstMatch
            guard picker.waitForExistence(timeout: 20) else {
                return XCTFail("Files navigation bar unavailable after recap.save\n\(app.debugDescription)")
            }
            let local = app.otherElements.matching(NSPredicate(
                format: "identifier IN %@", [
                    "DOC.browsingRoot Source: com.apple.FileProvider.LocalStorage, Title: On My iPhone",
                    "DOC.browsingRoot Source: com.apple.FileProvider.LocalStorage, Title: このiPhone内"
                ])).firstMatch
            guard local.waitForExistence(timeout: 15) else {
                return XCTFail("Files appeared without a verified LocalStorage root\n\(app.debugDescription)")
            }
            let bar = local.navigationBars[barID]
            let localTitle = bar.staticTexts.matching(NSPredicate(
                format: "label IN %@", ["On My iPhone", "このiPhone内"]
            )).firstMatch
            guard localTitle.waitForExistence(timeout: 8) else {
                return XCTFail("LocalStorage title missing\n\(app.debugDescription)")
            }
            let save = bar.buttons.matching(NSPredicate(format: "label IN %@", ["Save", "保存"])).firstMatch
            guard save.waitForExistence(timeout: 5),
                  save.wait(for: \.isEnabled, toEqual: true, timeout: 5),
                  save.wait(for: \.isHittable, toEqual: true, timeout: 5),
                  local.exists, localTitle.exists else {
                return XCTFail("Local destination and actionable Save not confirmed\n\(app.debugDescription)")
            }
            save.tap()
            XCTAssertTrue(bar.waitForNonExistence(timeout: 10))
        }
        let title = english ? "Race recap" : "レースの振り返り"
        tap(app.navigationBars[title].buttons.firstMatch)
        tap(app.buttons[english ? "Cancel" : "キャンセル"])
        enterReview(english: english)
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        tap(app.buttons["recap.preview"])
        XCTAssertTrue(image.waitForExistence(timeout: 10))
        XCTAssertTrue(image.label.contains("Water"))
        XCTAssertFalse(image.label.contains("7824"))
        XCTAssertFalse(image.label.contains("Private memo"))
    }

    func testRecapProShare() {
        openRecap()
        tap(app.buttons["recap.share"])
        XCTAssertTrue(app.otherElements["ActivityListView"].waitForExistence(timeout: 10)
            || app.buttons["コピー"].exists || app.buttons["Copy"].exists
            || app.buttons["ファイルに保存"].exists || app.buttons["Save to Files"].exists,
            app.debugDescription)
    }

    func testRaceDayPauseAndRestore() {
        app.launchArguments.append("--preparation-fixture")
        app.launch()
        tap(app.staticTexts["Warning race"])
        tap(app.buttons["pro.raceDay"])
        tap(app.buttons["レースを開始"])
        tap(app.buttons["開始"])
        XCTAssertTrue(app.staticTexts["進行中"].waitForExistence(timeout: 10))
        tap(app.buttons["一時停止"])
        tap(app.sheets.buttons["一時停止"])
        XCTAssertTrue(app.staticTexts["一時停止中"].waitForExistence(timeout: 10))
        app.terminate()
        app.launchArguments.removeAll { $0 == "--reset-ui-testing" || $0 == "--preparation-fixture" || $0 == "--pro-ui-testing" }
        app.launch()
        tap(app.staticTexts["Warning race"])
        tap(app.buttons["pro.raceDay"])
        XCTAssertTrue(app.staticTexts["一時停止中"].waitForExistence(timeout: 10))
        tap(app.buttons["再開"])
        XCTAssertTrue(app.staticTexts["進行中"].waitForExistence(timeout: 10))
        tap(app.buttons["レースを終了"])
        tap(app.sheets.buttons["終了"])
        if app.buttons["閉じる"].waitForExistence(timeout: 2) { tap(app.buttons["閉じる"]) }
        tap(app.buttons["pro.raceDay"])
        XCTAssertTrue(app.buttons["paywall.close"].waitForExistence(timeout: 10))
    }

    func testEnglishGuidedCreation() {
        app.launchArguments = ["--ui-testing", "--reset-ui-testing", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "--pro-ui-testing"]
        app.launch()
        XCTAssertTrue(app.navigationBars["Races"].waitForExistence(timeout: 10))
        tap(app.buttons["races.add"])
        XCTAssertTrue(app.textFields["creation.name"].waitForExistence(timeout: 10))
        app.textFields["creation.name"].tap()
        app.textFields["creation.name"].typeText("City Marathon")
        tap(app.buttons["creation.keyboardDone"])
        app.swipeDown()
        screenshot("english-race-details")
        tap(app.buttons["creation.next"])
        XCTAssertTrue(app.staticTexts["creation.step"].label.contains("Pace"))
        let minutes = app.staticTexts["Minutes"]
        XCTAssertTrue(minutes.waitForExistence(timeout: 5))
        XCTAssertLessThan(minutes.frame.height, 40, "Minutes should remain on one line at the default text size")
        for _ in 0..<4 { tap(app.buttons["creation.next"]) }
        screenshot("english-race-review")
        tap(app.buttons["creation.save"])
        XCTAssertTrue(app.navigationBars["Race Card export"].waitForExistence(timeout: 10))
        screenshot("english-race-card")
        tap(app.buttons["creation.done"])
        XCTAssertTrue(app.staticTexts["City Marathon"].waitForExistence(timeout: 10))
        screenshot("english-race-list")
        app.terminate()
        app.launchArguments = ["--ui-testing", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP", "--pro-ui-testing"]
        app.launch()
        XCTAssertTrue(app.staticTexts["City Marathon"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.navigationBars["レース一覧"].exists)
        screenshot("japanese-race-list")
    }

    func testMissingNameCanBeFixedFromReview() {
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launch()
        XCTAssertTrue(app.navigationBars["レース一覧"].waitForExistence(timeout: 20))
        tap(app.buttons["races.add"])
        for _ in 0..<5 { tap(app.buttons["creation.next"]) }
        XCTAssertFalse(app.buttons["creation.save"].isEnabled)
        tap(app.buttons["creation.fixName"])
        XCTAssertTrue(app.staticTexts["creation.step"].label.contains("大会情報"))
        tap(app.textFields["creation.name"])
        app.textFields["creation.name"].typeText("First race")
        tap(app.buttons["creation.keyboardDone"])
        for _ in 0..<5 { tap(app.buttons["creation.next"]) }
        tap(app.buttons["creation.save"])
        XCTAssertTrue(app.staticTexts["First race"].waitForExistence(timeout: 10))
    }

    func testInvalidDistanceCanBeFixedFromReview() {
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launch()
        XCTAssertTrue(app.navigationBars["レース一覧"].waitForExistence(timeout: 20))
        tap(app.buttons["races.add"])
        tap(app.textFields["creation.name"])
        app.textFields["creation.name"].typeText("Distance race")
        tap(app.buttons["creation.keyboardDone"])
        tap(app.switches["任意の距離を指定"])
        let distance = app.textFields["creation.customDistance"]
        tap(distance)
        distance.press(forDuration: 1.2)
        if app.menuItems["すべてを選択"].waitForExistence(timeout: 2) {
            app.menuItems["すべてを選択"].tap()
            distance.typeText("201")
        } else {
            XCTFail("距離を選択できませんでした")
            return
        }
        tap(app.buttons["creation.keyboardDone"])
        for _ in 0..<5 { tap(app.buttons["creation.next"]) }
        XCTAssertFalse(app.buttons["creation.save"].isEnabled)
        tap(app.buttons["creation.fixDistance"])
        XCTAssertTrue(app.staticTexts["creation.step"].label.contains("大会情報"))
        XCTAssertTrue(distance.exists)
    }

    func testGuidedCreationPersistsAndLeadsToRaceCard() {
        app.launch()
        tap(app.buttons["races.add"])
        tap(app.textFields["creation.name"])
        app.textFields["creation.name"].typeText("UI race")
        tap(app.buttons["creation.keyboardDone"])
        tap(app.buttons["creation.next"])
        XCTAssertTrue(app.staticTexts["creation.step"].label.contains("ペース"))
        // Kill/relaunch, rather than only navigating back, to verify durable input.
        app.terminate()
        app.launchArguments.removeAll { $0 == "--reset-ui-testing" }
        app.launch()
        tap(app.buttons["races.add"])
        XCTAssertTrue(app.staticTexts["creation.step"].label.contains("ペース"))
        tap(app.buttons["creation.previous"])
        XCTAssertEqual(app.textFields["creation.name"].value as? String, "UI race")
        for title in ["ペース", "通過地点", "補給", "持ち物・準備", "確認・出力"] {
            tap(app.buttons["creation.next"])
            XCTAssertTrue(app.staticTexts["creation.step"].label.contains(title))
        }
        screenshot("guided-output")
        tap(app.buttons["creation.save"])
        XCTAssertTrue(app.navigationBars["Race Card出力"].waitForExistence(timeout: 10))
        tap(app.buttons["creation.done"])
        XCTAssertTrue(app.staticTexts["UI race"].waitForExistence(timeout: 10))
        tap(app.buttons["races.add"])
        XCTAssertNotEqual(app.textFields["creation.name"].value as? String, "UI race")
    }

    func testWarningDashboardLinksToCourseFuelingAndChecklist() {
        app.launchArguments.append("--preparation-fixture")
        app.launch()
        tap(app.staticTexts["Warning race"])
        XCTAssertTrue(app.buttons["preparation.checkpoints"].label.contains("関門超過"))
        XCTAssertTrue(app.buttons["preparation.fueling"].label.contains("補給未設定"))
        XCTAssertTrue(app.buttons["preparation.checklist"].label.contains("必須項目"))
        screenshot("preparation-warnings")
        tap(app.buttons["preparation.checkpoints"])
        XCTAssertTrue(app.navigationBars["チェックポイント"].waitForExistence(timeout: 10))
        tap(app.buttons["checkpoints.cancel"])
        tap(app.buttons["planEditor.cancel"])
        tap(app.buttons["preparation.fueling"])
        XCTAssertTrue(app.navigationBars["補給・給水プラン"].waitForExistence(timeout: 10))
        tap(app.buttons["fueling.cancel"])
        tap(app.buttons["planEditor.cancel"])
        tap(app.buttons["preparation.checklist"])
        XCTAssertTrue(app.navigationBars["レースのチェックリスト"].waitForExistence(timeout: 10))
        tap(app.switches["準備完了"])
        XCTAssertEqual(app.switches["準備完了"].value as? String, "1")
        tap(app.buttons["checklist.save"])
        XCTAssertTrue(app.buttons["preparation.checklist"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["preparation.checklist"].label.contains("入力済み"))
    }

    func testLegacyInputAvailableWithLargeTextAndDarkMode() {
        app.launchArguments += ["--large-ui-testing", "--dark-ui-testing"]
        app.launch()
        tap(app.buttons["races.add"])
        tap(app.switches["creation.guided"])
        tap(app.textFields["creation.name"])
        app.textFields["creation.name"].typeText("Legacy race")
        tap(app.buttons["creation.keyboardDone"])
        tap(app.buttons["creation.save"])
        XCTAssertTrue(app.navigationBars["Race Card出力"].waitForExistence(timeout: 10))
        screenshot("large-dark-race-card")
        tap(app.buttons["creation.done"])
        XCTAssertTrue(app.staticTexts["Legacy race"].waitForExistence(timeout: 10))
    }

    private func assertPaywallAndClose() {
        XCTAssertTrue(app.navigationBars["Proのご案内"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["paywall.priceUnavailable"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["paywall.price"].exists)
        tap(app.buttons["paywall.retry"])
        XCTAssertTrue(app.staticTexts["paywall.priceUnavailable"].waitForExistence(timeout: 10))
        tap(app.buttons["paywall.close"])
    }

    func testFreeCreationGatesEveryAdvancedFeatureAndKeepsDraftOnDismiss() {
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launchArguments += ["--large-ui-testing", "--dark-ui-testing"]
        app.launch()
        tap(app.buttons["races.add"])
        tap(app.textFields["creation.name"])
        app.textFields["creation.name"].typeText("Free race")
        tap(app.buttons["creation.keyboardDone"])
        tap(app.buttons["pro.planReuse"])
        screenshot("paywall-large-dark")
        assertPaywallAndClose()
        tap(app.buttons["pro.preparationDashboard"])
        assertPaywallAndClose()
        for feature in ["paceStrategies", "checkpoints", "fuelingPlan", "customChecklist"] {
            tap(app.buttons["creation.next"])
            tap(app.buttons["pro.\(feature)"])
            assertPaywallAndClose()
        }
        tap(app.buttons["creation.next"])
        tap(app.buttons["creation.preview"])
        assertPaywallAndClose()
        app.terminate()
        app.launchArguments.removeAll { $0 == "--reset-ui-testing" }
        app.launch()
        tap(app.buttons["races.add"])
        XCTAssertTrue(app.staticTexts["creation.step"].label.contains("確認・出力"))
        // Saving this restored draft and finding its original name below proves
        // that the input survived all paywall dismissals and the app restart.
        tap(app.buttons["creation.save"])
        XCTAssertTrue(app.staticTexts["Free race"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.navigationBars["Race Card出力"].exists)
        tap(app.staticTexts["Free race"])
        XCTAssertTrue(app.buttons["編集"].waitForExistence(timeout: 10))
        screenshot("free-saved-detail-large-dark")
    }

    func testFreeSavedAdvancedRaceRemainsReadableAndBasicEditingAndChecksWork() {
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launchArguments.append("--preparation-fixture")
        app.launch()
        tap(app.staticTexts["Warning race"])
        tap(app.staticTexts["Late cutoff"])
        // A partially visible switch can report isHittable even when its center
        // lies below the screen. Bring the checklist fully into view first.
        app.swipeUp()
        tap(app.switches["Required gear"])
        XCTAssertEqual(app.switches["Required gear"].value as? String, "1")
        tap(app.buttons["pro.customChecklist"])
        assertPaywallAndClose()
        tap(app.buttons["編集"])
        let nameField = app.textFields["planEditor.name"]
        tap(nameField)
        if !app.keyboards.firstMatch.waitForExistence(timeout: 3) {
            // Tap the text itself if the sheet transition consumed the first tap.
            nameField.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap()
        }
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
        nameField.typeText(" updated")
        tap(app.buttons["pro.checkpoints"])
        assertPaywallAndClose()
        tap(app.buttons["planEditor.save"])
        tap(app.staticTexts["Late cutoff"])
        app.swipeUp()
        tap(app.switches["Required gear"])
        // Basic editing has not reset the saved checked state.
        XCTAssertEqual(app.switches["Required gear"].value as? String, "0")
        app.terminate()
        app.launchArguments.removeAll { $0 == "--reset-ui-testing" || $0 == "--preparation-fixture" }
        app.launch()
        tap(app.staticTexts["Warning race updated"])
        tap(app.staticTexts["Late cutoff"])
        screenshot("free-existing-advanced-race")
    }

    func testFreeShorterDistanceOffersConfirmedCheckpointCleanup() {
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launchArguments.append("--checkpoint-cleanup-fixture")
        app.launch()
        tap(app.staticTexts["Shorten race"])
        tap(app.buttons["編集"])
        let distancePicker = app.buttons.matching(
            NSPredicate(format: "label CONTAINS %@", "10km")
        ).firstMatch
        tap(distancePicker)
        tap(app.buttons["5km"])
        XCTAssertFalse(app.buttons["planEditor.save"].isEnabled)
        tap(app.buttons["planEditor.cleanupInvalidAdvancedData"])
        XCTAssertTrue(app.alerts["保存済みデータを整理しますか？"].waitForExistence(timeout: 5))
        tap(app.alerts.buttons["キャンセル"])
        XCTAssertFalse(app.buttons["planEditor.save"].isEnabled)
        tap(app.buttons["planEditor.cleanupInvalidAdvancedData"])
        tap(app.alerts.buttons["整理する"])
        XCTAssertTrue(app.buttons["planEditor.save"].isEnabled)
        tap(app.buttons["planEditor.save"])
        XCTAssertTrue(app.navigationBars["Shorten race"].waitForExistence(timeout: 10))
        app.terminate()
        app.launchArguments.removeAll {
            $0 == "--reset-ui-testing" || $0 == "--checkpoint-cleanup-fixture"
        }
        app.launch()
        tap(app.staticTexts["Shorten race"])
        tap(app.buttons["編集"])
        XCTAssertTrue(app.staticTexts["1地点を設定済み"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["planEditor.cleanupInvalidAdvancedData"].exists)
        XCTAssertTrue(app.buttons["planEditor.save"].isEnabled)
    }

    func testFreeShorterTargetCanKeepCheckpointAndClearInvalidTimes() {
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launchArguments.append("--target-cleanup-fixture")
        app.launch()
        tap(app.staticTexts["Shorten target"])
        tap(app.buttons["編集"])
        let minutes = app.pickerWheels.firstMatch
        XCTAssertTrue(minutes.waitForExistence(timeout: 10))
        minutes.adjust(toPickerWheelValue: "20分")
        XCTAssertFalse(app.buttons["planEditor.save"].isEnabled)
        tap(app.buttons["planEditor.cleanupInvalidAdvancedData"])
        XCTAssertTrue(app.alerts["保存済みデータを整理しますか？"].waitForExistence(timeout: 5))
        tap(app.alerts.buttons["整理する"])
        XCTAssertTrue(app.buttons["planEditor.save"].isEnabled)
        tap(app.buttons["planEditor.save"])
        XCTAssertTrue(app.navigationBars["Shorten target"].waitForExistence(timeout: 10))
        app.terminate()
        app.launchArguments.removeAll {
            $0 == "--reset-ui-testing" || $0 == "--target-cleanup-fixture"
        }
        app.launch()
        tap(app.staticTexts["Shorten target"])
        tap(app.buttons["編集"])
        XCTAssertTrue(app.staticTexts["1地点を設定済み"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.pickerWheels.firstMatch.value as? String, "20分")
        XCTAssertFalse(app.buttons["planEditor.cleanupInvalidAdvancedData"].exists)
    }

    func testPaywallInformationAccessibilityAndDismissal() throws {
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launch()
        tap(app.buttons["pro.information"])
        XCTAssertTrue(app.navigationBars["Proのご案内"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.images["paywall.sampleRaceCard"].waitForExistence(timeout: 10))
        let enlarge = app.buttons["paywall.enlargeSample"]
        for _ in 0..<5 where !enlarge.isHittable { app.scrollViews.firstMatch.swipeUp() }
        tap(enlarge)
        XCTAssertTrue(app.scrollViews["paywall.enlargedSample"].waitForExistence(timeout: 5))
        tap(app.buttons["paywall.closeSample"])
        XCTAssertTrue(app.navigationBars["Proのご案内"].waitForExistence(timeout: 5))
        try app.performAccessibilityAudit(for: [.dynamicType, .textClipped, .sufficientElementDescription]) { issue in
            if let element = issue.element { print("Paywall audit issue: \(element.debugDescription)") }
            return false // Report every issue; never suppress a failed audit.
        }
        screenshot("paywall-information-accessibility")
        assertPaywallAndClose()
        XCTAssertTrue(app.buttons["races.add"].waitForExistence(timeout: 10))
    }

    func testPaywallMaximumTextDarkModeDismissal() {
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launchArguments += ["--large-ui-testing", "--dark-ui-testing"]
        app.launch()
        tap(app.buttons["pro.information"])
        XCTAssertTrue(app.navigationBars["Proのご案内"].waitForExistence(timeout: 10))
        screenshot("paywall-maximum-text-dark")
        let terms = app.staticTexts["買い切り・一度の購入でPro機能を解放。サブスクリプションではありません。"]
        for _ in 0..<5 where !terms.isHittable {
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(terms.isHittable, "The purchase terms must be reachable at the largest text size")
        screenshot("paywall-maximum-text-terms")
        tap(app.buttons["paywall.close"])
        XCTAssertTrue(app.buttons["races.add"].waitForExistence(timeout: 10))
    }

    func testFreeChecklistTemplatesCanBeReadAndDeletedButRenameRequiresPro() {
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launchArguments.append("--checklist-template-fixture")
        app.launch()
        tap(app.buttons["races.settings"])
        tap(app.buttons["settings.checklistTemplates"])
        XCTAssertTrue(app.staticTexts["Saved checklist"].waitForExistence(timeout: 10))
        tap(app.buttons["2項目を確認"])
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Saved gear")).firstMatch.exists)
        tap(app.buttons["pro.customChecklist"])
        assertPaywallAndClose()
        tap(app.buttons["削除"])
        tap(app.alerts.buttons["削除"])
        XCTAssertFalse(app.staticTexts["Saved checklist"].exists)
        XCTAssertTrue(app.staticTexts["標準の持ち物10項目"].exists)
    }

    func testTemplateSavePreviewAndCancelDuringCreation() {
        app.launchArguments.append("--preparation-fixture")
        app.launch()
        tap(app.staticTexts["Warning race"])
        tap(app.buttons.matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", "pro.planReuse", "テンプレートとして保存")).firstMatch)
        XCTAssertTrue(app.alerts["計画テンプレートを保存"].waitForExistence(timeout: 5))
        tap(app.alerts.buttons["保存"])
        tap(app.alerts.buttons["OK"])
        app.navigationBars.buttons.firstMatch.tap()
        tap(app.buttons["races.add"])
        tap(app.buttons["pro.planReuse"])
        let saved = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "reuse.template.")).firstMatch
        tap(saved)
        XCTAssertTrue(app.staticTexts["内容の確認"].waitForExistence(timeout: 5))
        tap(app.staticTexts["Required gear"])
        tap(app.buttons["キャンセル"])
        XCTAssertTrue(app.textFields["creation.name"].exists)
        XCTAssertNotEqual(app.textFields["creation.name"].value as? String, "Warning race")
    }

    func testFreeWeatherPrepSavesAndRestores() {
        app.launchArguments.append("--preparation-fixture")
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launch()
        tap(app.staticTexts["Warning race"])
        tap(app.buttons["weather.edit"])
        tap(app.buttons["weather.cold"])
        tap(app.buttons["weather.cold"])
        tap(app.buttons["weather.rain"])
        tap(app.buttons["weather.insertNote"])
        tap(app.buttons["weather.save"])
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "スタート前のトイレ")).firstMatch.waitForExistence(timeout: 10))
        app.terminate()
        app.launchArguments.removeAll { $0 == "--reset-ui-testing" || $0 == "--preparation-fixture" }
        app.launch()
        tap(app.staticTexts["Warning race"])
        tap(app.buttons["weather.edit"])
        let note = app.descendants(matching: .any)["weather.note"].firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 10))
        XCTAssertTrue((note.value as? String ?? "").contains("スタート前のトイレ"))
        XCTAssertFalse(app.buttons["weather.insertNote"].exists)
        // Duplicates are checked in the focused model test, independently of lazy list scrolling.
        tap(app.buttons["キャンセル"])
    }

    func testPreRaceActivitiesSaveAndCancel() {
        app.launchArguments.append("--preparation-fixture")
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launch()
        tap(app.staticTexts["Warning race"])
        tap(app.buttons["activities.edit"])
        tap(app.buttons["activities.add"])
        let name = app.textFields["予定名"].firstMatch
        tap(name)
        name.typeText("受付")
        tap(app.buttons["activities.save"])
        XCTAssertTrue(app.staticTexts["受付"].waitForExistence(timeout: 10))
        tap(app.buttons["activities.edit"])
        tap(app.buttons["この予定を削除"])
        tap(app.buttons["キャンセル"])
        XCTAssertTrue(app.staticTexts["受付"].exists)
        tap(app.buttons["activities.edit"])
        tap(app.buttons["この予定を削除"])
        tap(app.buttons["activities.save"])
        XCTAssertFalse(app.staticTexts["受付"].exists)
    }

    func testGenerateActivitiesCanBeCancelledOrSaved() {
        app.launchArguments.append("--preparation-fixture")
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launch()
        tap(app.staticTexts["Warning race"])
        tap(app.buttons["activities.edit"])
        tap(app.buttons["activities.generate"])
        XCTAssertTrue(app.navigationBars["スタートから逆算"].waitForExistence(timeout: 5))
        tap(app.switches["activities.suggestion.arrival"])
        tap(app.navigationBars["スタートから逆算"].buttons["キャンセル"])
        XCTAssertFalse(app.textFields["予定名"].exists)
        tap(app.buttons["activities.generate"])
        tap(app.switches["activities.suggestion.arrival"])
        tap(app.buttons["activities.confirmSuggestions"])
        XCTAssertTrue(app.textFields["予定名"].waitForExistence(timeout: 5))
        tap(app.buttons["activities.save"])
        XCTAssertTrue(app.staticTexts["会場到着"].waitForExistence(timeout: 5))
        tap(app.buttons["activities.edit"])
        tap(app.buttons["activities.generate"])
        tap(app.switches["activities.suggestion.arrival"])
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "同じ名前の予定")).firstMatch.waitForExistence(timeout: 5))
        tap(app.navigationBars["スタートから逆算"].buttons["キャンセル"])
        tap(app.navigationBars["行動予定を編集"].buttons["キャンセル"])
    }

    func testProCreationCanOpenAdvancedEditorsWithoutPaywall() {
        app.launch()
        tap(app.buttons["races.add"])
        tap(app.buttons["pro.planReuse"])
        XCTAssertTrue(app.navigationBars["計画の設定を再利用"].waitForExistence(timeout: 10))
        tap(app.buttons["キャンセル"])
        for (feature, title) in [
            ("paceStrategies", "ペース戦略"), ("checkpoints", "チェックポイント"),
            ("fuelingPlan", "補給・給水プラン"), ("customChecklist", "レースのチェックリスト")
        ] {
            tap(app.buttons["creation.next"])
            tap(app.buttons["pro.\(feature)"])
            XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 10))
            XCTAssertFalse(app.navigationBars["Proのご案内"].exists)
            tap(app.buttons["キャンセル"])
        }
    }

    func testPaywallRestoresWithoutProductPriceAndUnlocksProEntry() {
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launchArguments.append("--restore-pro-ui-testing")
        app.launch()
        tap(app.buttons["pro.information"])
        XCTAssertTrue(app.staticTexts["paywall.priceUnavailable"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["paywall.purchase"].isEnabled)
        tap(app.buttons["pro.restore"])
        XCTAssertTrue(app.staticTexts["pro.purchaseFeedback"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["pro.purchaseFeedback"].label, "購入を復元しました。Proを利用できます。")
        XCTAssertFalse(app.buttons["paywall.purchase"].exists)
        tap(app.buttons["paywall.close"])
        XCTAssertTrue(app.buttons["pro.information"].label.contains("Pro 解放済み"))
        tap(app.buttons["races.add"])
        tap(app.buttons["pro.planReuse"])
        XCTAssertTrue(app.navigationBars["計画の設定を再利用"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.navigationBars["Proのご案内"].exists)
    }

    func testSettingsRestoreReportsNoPurchaseAndKeepsFreeCreationAvailable() {
        app.launchArguments.removeAll { $0 == "--pro-ui-testing" }
        app.launch()
        tap(app.buttons["races.settings"])
        tap(app.buttons["pro.restore"])
        XCTAssertTrue(app.staticTexts["pro.purchaseFeedback"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["pro.purchaseFeedback"].label.contains("購入が見つかりませんでした"))
        XCTAssertTrue(app.buttons["pro.restore"].isEnabled)
        tap(app.buttons["完了"])
        tap(app.buttons["races.add"])
        XCTAssertTrue(app.textFields["creation.name"].waitForExistence(timeout: 10))
    }
}
