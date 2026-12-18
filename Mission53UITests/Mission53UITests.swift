import XCTest
final class Mission53UITests: XCTestCase {
    func testLaunchAndNavigation() {
        let app=XCUIApplication()
        app.launch()
        let setup=app.buttons["Set up my mission"]
        if setup.waitForExistence(timeout:3) { setup.tap() }
        XCTAssertTrue(app.tabBars.buttons["Mission"].waitForExistence(timeout:5))
        app.tabBars.buttons["Calendar"].tap()
        XCTAssertTrue(app.navigationBars["Training calendar"].exists)
        app.tabBars.buttons["Exercises"].tap()
        XCTAssertTrue(app.navigationBars["Exercise library"].exists)
        app.tabBars.buttons["Progress"].tap()
        XCTAssertTrue(app.buttons["Log measurements"].exists)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Mission"].waitForExistence(timeout:5))
    }
}
