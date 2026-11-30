import XCTest

/// Screenshots captured on a real iOS Simulator build, not synthetic mockups.
final class CleanUpUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testWelcomeSettingsAndPermission() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-cleanup.appearance", "light"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Faites de la place, simplement."].waitForExistence(timeout: 15))
        let screen = app.screenshot().image.size
        XCTAssertGreaterThan(screen.height / max(1, screen.width), 1.95,
                             "CleanUp ne doit pas revenir à une fenêtre 320 × 480 sur un iPhone moderne")
        keepScreenshot(named: "01-accueil", app: app)

        let settings = app.buttons["home.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        XCTAssertTrue(settings.isHittable, "Réglages doit rester dans la zone visible")
        settings.tap()
        XCTAssertTrue(app.staticTexts["settings.title"].waitForExistence(timeout: 5))
        keepScreenshot(named: "09-reglages", app: app)

        let close = app.buttons["settings.close"]
        XCTAssertTrue(close.isHittable)
        close.tap()
        for id in ["screenshots", "similar", "largeVideos"] {
            let category = app.buttons["home.category.\(id)"]
            XCTAssertTrue(category.waitForExistence(timeout: 5))
            XCTAssertTrue(category.isHittable, "La catégorie \(id) est visible et accessible.")
            category.tap()
            XCTAssertTrue(app.staticTexts["Accès à vos photos"].waitForExistence(timeout: 5))
            if id == "largeVideos" { keepScreenshot(named: "02-autorisation", app: app) }
            app.buttons["Plus tard"].tap()
        }
    }

    private func keepScreenshot(named title: String, app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = title
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
