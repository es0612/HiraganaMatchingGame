import XCTest

/// 一時的な撮影用（#188）。main に入れない
final class StoreShotsTemp: XCTestCase {
    private let app = XCUIApplication()
    
    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    
    private func question() -> String? {
        let text = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH 'は どれかな？'")).firstMatch
        guard text.waitForExistence(timeout: 20) else { return nil }
        return String(text.label.dropFirst().prefix(1))
    }
    
    /// 1 レベルを遊ぶ。wrongAt の問題だけ、わざとまちがえる
    private func play(level: Int, wrongAt: Int? = nil) {
        for number in 1 ... 5 {
            guard let target = question() else { return XCTFail("問題が出ない \(level)-\(number)") }
            let choices = app.buttons.matching(NSPredicate(format: "label ENDSWITH 'の絵'"))
            XCTAssertTrue(choices.firstMatch.waitForExistence(timeout: 10))
            sleep(1)
            shot("q-\(level)-\(number)-\(target)")
            let isWrong = number == wrongAt
            let format = isWrong ? "label ENDSWITH 'の絵' AND NOT label BEGINSWITH %@" : "label ENDSWITH 'の絵' AND label BEGINSWITH %@"
            app.buttons.matching(NSPredicate(format: format, target)).firstMatch.tap()
            if level == 1, number == 2 { shot("praise-\(target)") }
            let current = app.staticTexts["「\(target)」は どれかな？"]
            _ = current.waitForNonExistence(timeout: 10)
        }
        XCTAssertTrue(app.buttons["もういちど"].waitForExistence(timeout: 20))
        sleep(6) // 紙吹雪と、レベルが開いた知らせを待つ
        let close = app.buttons["とじる"]
        if close.exists {
            shot("unlock-\(level)")
            close.tap()
            sleep(2)
        }
        shot("end-\(level)")
    }
    
    func testStoreShots() {
        continueAfterFailure = true
        app.launchArguments = ["-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        app.launch()
        let choice = app.buttons["ありさん"]
        XCTAssertTrue(choice.waitForExistence(timeout: 60))
        sleep(2)
        shot("tutorial")
        choice.tap()
        let finish = app.buttons["tutorial.finish"]
        XCTAssertTrue(finish.waitForExistence(timeout: 15))
        sleep(2)
        shot("tutorial-praise")
        finish.tap()
        
        play(level: 1)
        for level in 2 ... 3 {
            app.buttons["もどる"].tap()
            let card = app.buttons["home.level.\(level)"]
            XCTAssertTrue(card.waitForExistence(timeout: 15))
            sleep(1)
            card.tap()
            play(level: level, wrongAt: level == 3 ? 3 : nil)
        }
        app.buttons["もどる"].tap()
        XCTAssertTrue(app.buttons["コレクション"].waitForExistence(timeout: 15))
        sleep(2)
        shot("home")
        app.buttons["コレクション"].tap()
        XCTAssertTrue(app.staticTexts["ひらがなコレクション"].waitForExistence(timeout: 15))
        sleep(2)
        shot("collection")
    }
}
