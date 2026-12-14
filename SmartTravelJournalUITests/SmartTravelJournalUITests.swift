import XCTest

/// One walk through the app as a user would, saving a screenshot at each step
/// (kept in the test report, and written to SCREENSHOT_DIR when set).
/// CI sets the simulator's location to San Francisco (37.7749, -122.4194) before the run.
final class SmartTravelJournalUITests: XCTestCase {

    private let newTrip = "Weekend in San Francisco"
    private let newEntry = "Golden Gate at sunset"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testJourneyThroughTheApp() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-resetStore"]
        app.launch()

        // Charts and Trips start empty.
        XCTAssertTrue(app.navigationBars["My Trips"].waitForExistence(timeout: 30))
        app.tabBars.buttons["Charts"].tap()
        XCTAssertTrue(element(app, containing: "No Data Yet").waitForExistence(timeout: 10))
        snap("01-charts-empty")
        app.tabBars.buttons["Trips"].tap()
        XCTAssertTrue(element(app, containing: "No Trips Yet").waitForExistence(timeout: 10))
        snap("02-trips-empty")

        // Sample trips.
        app.buttons["Add Sample Trips"].tap()
        XCTAssertTrue(row(app, containing: "Kyoto in Autumn").waitForExistence(timeout: 10))
        XCTAssertTrue(row(app, containing: "Nile Journey").exists)
        settle()
        snap("03-trips-samples")

        // Create a trip.
        app.buttons["Add Trip"].tap()
        let tripTitle = app.textFields["Title"]
        XCTAssertTrue(tripTitle.waitForExistence(timeout: 10))
        tripTitle.tap()
        tripTitle.typeText(newTrip + "\n")
        app.buttons["City image"].tap()
        settle()
        snap("04-new-trip")
        app.buttons["Save"].tap()

        let tripRow = row(app, containing: newTrip)
        XCTAssertTrue(tripRow.waitForExistence(timeout: 10))
        settle()
        snap("05-trips-with-new-trip")

        // Trip detail, still empty.
        open(tripRow, until: element(app, containing: "Add journal entries to generate"))
        settle()
        snap("06-trip-detail-empty")

        // New entry: location and weather fill in, then title, text, mood and image.
        let addEntry = app.buttons["Add Entry"]
        scrollUntilHittable(app, addEntry)
        addEntry.tap()
        let entryTitle = app.textFields["Title"]
        XCTAssertTrue(entryTitle.waitForExistence(timeout: 10))
        allowLocationIfAsked()
        XCTAssertTrue(element(app, containing: "37.7749").waitForExistence(timeout: 30), "The location did not appear in the editor")
        let weather = element(app, containing: "°C")
        if !weather.waitForExistence(timeout: 45) {
            snap("07-entry-editor-weather-missing")
            XCTFail("The weather did not load")
        }
        entryTitle.tap()
        entryTitle.typeText(newEntry + "\n")
        let body = textInput(app, placeholder: "What happened?")
        body.tap()
        body.typeText("Walked across the bridge as the fog rolled in. Cold, windy and beautiful.")
        // A small upward drag hides the keyboard (a downward swipe would dismiss the sheet).
        nudge(app)
        settle()
        snap("07-entry-editor-location-weather")
        let excited = app.buttons["Excited"]
        scrollUntilHittable(app, excited)
        excited.tap()
        let cityImage = app.buttons["City image"]
        scrollUntilHittable(app, cityImage)
        cityImage.tap()
        settle()
        snap("08-entry-editor-mood-image")
        app.buttons["Save"].tap()

        // The entry shows in the trip with its tags; the summary card shows the AI summary, or
        // one built from the entries where the on-device model cannot run (as on the Simulator).
        let entryRow = row(app, containing: newEntry)
        XCTAssertTrue(entryRow.waitForExistence(timeout: 10))
        XCTAssertTrue(summaryDone(app).waitForExistence(timeout: 60), "The trip summary did not appear")
        settle(2)
        snap("09-trip-detail-with-entry")

        // Entry detail, then edit its mood.
        let editEntry = toolbarButton(app, labels: ["Edit Entry"], wait: 0)
        open(entryRow, until: editEntry)
        XCTAssertTrue(app.staticTexts[newEntry].exists)
        XCTAssertTrue(element(app, containing: "Excited").exists)
        settle(2)
        snap("10-entry-detail")
        editEntry.tap()
        let happy = app.buttons["Happy"]
        XCTAssertTrue(happy.waitForExistence(timeout: 10))
        scrollUntilHittable(app, happy)
        happy.tap()
        app.buttons["Save"].tap()
        XCTAssertTrue(element(app, containing: "Happy").waitForExistence(timeout: 10))
        settle()
        snap("11-entry-detail-edited")
        goBack(app)
        goBack(app)

        // Search trips.
        let tripSearch = app.searchFields["Search trips"]
        XCTAssertTrue(tripSearch.waitForExistence(timeout: 10))
        tripSearch.tap()
        tripSearch.typeText("kyo")
        XCTAssertTrue(row(app, containing: "Kyoto in Autumn").waitForExistence(timeout: 5))
        XCTAssertFalse(row(app, containing: "Lisbon by the Sea").exists)
        settle()
        snap("12-trips-search")
        tripSearch.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3))
        XCTAssertTrue(row(app, containing: "Lisbon by the Sea").waitForExistence(timeout: 5))
        // End the search: the keyboard would otherwise hide the tab bar.
        endSearch(app)

        // Swipe to delete a trip.
        let alps = row(app, containing: "Swiss Alps Hike")
        scrollUntilHittable(app, alps)
        alps.swipeLeft()
        app.buttons["Delete"].tap()
        XCTAssertTrue(waitForDisappearance(row(app, containing: "Swiss Alps Hike")))
        settle()
        snap("13-trips-after-delete")

        // Map: 11 sample entries left plus the new one.
        app.tabBars.buttons["Map"].tap()
        XCTAssertTrue(element(app, containing: "12 entries on map").waitForExistence(timeout: 15))
        settle(4)
        snap("14-map-standard")
        app.buttons["Satellite"].tap()
        settle(4)
        snap("15-map-satellite")
        app.buttons["Standard"].tap()
        app.buttons["My Location"].tap()
        allowLocationIfAsked()
        settle(4)
        snap("16-map-my-location")

        // Charts.
        app.tabBars.buttons["Charts"].tap()
        XCTAssertTrue(element(app, containing: "Entries per Trip").waitForExistence(timeout: 10))
        settle(2)
        snap("17-charts-top")
        app.swipeUp()
        settle(2)
        snap("18-charts-trends")

        // Search entries in a trip, swipe to delete one, edit the trip's cover.
        app.tabBars.buttons["Trips"].tap()
        let lisbon = row(app, containing: "Lisbon by the Sea")
        scrollUntilHittable(app, lisbon)
        open(lisbon, until: toolbarButton(app, labels: ["Edit Trip", "Edit"], wait: 0))
        let entrySearch = app.searchFields["Search entries"]
        if !entrySearch.waitForExistence(timeout: 3) {
            app.swipeDown()
        }
        XCTAssertTrue(entrySearch.waitForExistence(timeout: 5))
        entrySearch.tap()
        // Return submits the search and hides the keyboard; the text stays.
        entrySearch.typeText("fado\n")
        settle(1)
        let fado = row(app, containing: "Fado in Alfama")
        scrollUntilHittable(app, fado)
        XCTAssertTrue(fado.waitForExistence(timeout: 5))
        XCTAssertFalse(row(app, containing: "Cascais beach day").exists)
        settle()
        snap("19-trip-entry-search")
        entrySearch.tap()
        entrySearch.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4))
        // The last entry sits below the keyboard; rows off screen are not in the
        // accessibility tree until they are scrolled into view.
        endSearch(app)
        let rainy = row(app, containing: "Rainy last morning")
        scrollUntilHittable(app, rainy)
        XCTAssertTrue(rainy.waitForExistence(timeout: 5))
        rainy.swipeLeft()
        app.buttons["Delete"].tap()
        XCTAssertTrue(waitForDisappearance(row(app, containing: "Rainy last morning")))
        settle()
        snap("20-trip-after-entry-delete")

        toolbarButton(app, labels: ["Edit Trip", "Edit"]).tap()
        let forest = app.buttons["Forest image"]
        XCTAssertTrue(forest.waitForExistence(timeout: 10))
        forest.tap()
        settle()
        snap("21-edit-trip")
        app.buttons["Save"].tap()
        goBack(app)

        // Relaunch: everything is still there.
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(row(app, containing: newTrip).waitForExistence(timeout: 30))
        XCTAssertTrue(row(app, containing: "Lisbon by the Sea").exists)
        XCTAssertFalse(row(app, containing: "Swiss Alps Hike").exists)
        XCTAssertTrue(row(app, containing: "Lisbon by the Sea").label.contains("3 entries"), "Lisbon should have 3 entries after the delete")
        settle()
        snap("22-trips-after-relaunch")
    }

    /// The trip screen's extras beyond the course project: the summary card, the mood filter,
    /// and sharing the trip as text.
    @MainActor
    func testMoodFilterAndShare() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-resetStore"]
        app.launch()

        let addSamples = app.buttons["Add Sample Trips"]
        XCTAssertTrue(addSamples.waitForExistence(timeout: 30))
        addSamples.tap()
        let nile = row(app, containing: "Nile Journey")
        XCTAssertTrue(nile.waitForExistence(timeout: 10))
        open(nile, until: toolbarButton(app, labels: ["Edit Trip", "Edit"], wait: 0))
        XCTAssertTrue(element(app, containing: "8 days").waitForExistence(timeout: 5))
        XCTAssertTrue(summaryDone(app).waitForExistence(timeout: 60), "The trip summary did not appear")
        settle(2)
        snap("23-trip-summary")

        // Filter by mood: two of the four Nile entries are Happy.
        let filter = toolbarButton(app, labels: ["Filter by Mood"])
        filter.tap()
        let happy = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Happy'")).firstMatch
        XCTAssertTrue(happy.waitForExistence(timeout: 5), "The mood menu did not open")
        settle(1)
        snap("24-mood-menu")
        happy.tap()
        settle()
        let museum = row(app, containing: "Egyptian Museum")
        scrollUntilHittable(app, museum)
        XCTAssertTrue(museum.waitForExistence(timeout: 5))
        XCTAssertTrue(row(app, containing: "Karnak temple").exists)
        XCTAssertFalse(row(app, containing: "The Giza pyramids").exists)
        XCTAssertFalse(row(app, containing: "Felucca at sunset").exists)
        settle()
        snap("25-mood-filter-happy")

        // All moods again.
        filter.tap()
        let allMoods = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'All Moods'")).firstMatch
        XCTAssertTrue(allMoods.waitForExistence(timeout: 5))
        allMoods.tap()
        let felucca = row(app, containing: "Felucca at sunset")
        scrollUntilHittable(app, felucca)
        XCTAssertTrue(felucca.waitForExistence(timeout: 5))

        // Share the trip as text: the share sheet opens.
        toolbarButton(app, labels: ["Share Trip"]).tap()
        let shareSheet = app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == 'ActivityListView' OR label == 'Copy' OR label == 'Save to Files'"
        )).firstMatch
        XCTAssertTrue(shareSheet.waitForExistence(timeout: 15), "The share sheet did not open")
        settle(2)
        snap("26-share-sheet")
    }

    // MARK: - Helpers

    /// The last line of the summary card: the AI caption, or the note that the summary was built
    /// from the entries because the on-device model could not run.
    @MainActor
    private func summaryDone(_ app: XCUIApplication) -> XCUIElement {
        let predicate = NSPredicate(format: "label BEGINSWITH 'Generated by' OR label CONTAINS[c] 'built from your entries'")
        return app.descendants(matching: .any).matching(predicate).firstMatch
    }

    /// A list row (a button or cell made of combined text) whose label contains `text`.
    @MainActor
    private func row(_ app: XCUIApplication, containing text: String) -> XCUIElement {
        let predicate = NSPredicate(
            format: "(elementType == %d OR elementType == %d) AND label CONTAINS %@",
            XCUIElement.ElementType.button.rawValue, XCUIElement.ElementType.cell.rawValue, text
        )
        return app.descendants(matching: .any).matching(predicate).firstMatch
    }

    /// A navigation bar button by any of its possible labels. On iOS 26 a plain text toolbar
    /// button keeps its title ("Edit") as its accessibility label.
    @MainActor
    private func toolbarButton(_ app: XCUIApplication, labels: [String], wait: TimeInterval = 10) -> XCUIElement {
        let predicate = NSPredicate(format: "label IN %@ OR identifier IN %@", labels, labels)
        let button = app.navigationBars.buttons.matching(predicate).firstMatch
        if wait == 0 || button.waitForExistence(timeout: wait) { return button }
        return app.buttons.matching(predicate).firstMatch
    }

    /// Taps a list row near its top left (the title, away from the tag strip) and waits for
    /// `next` to appear; taps once more in the middle if the first tap did not navigate.
    @MainActor
    private func open(_ rowElement: XCUIElement, until next: XCUIElement) {
        XCTAssertTrue(rowElement.waitForExistence(timeout: 10))
        rowElement.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.2)).tap()
        if next.waitForExistence(timeout: 6) { return }
        rowElement.tap()
        XCTAssertTrue(next.waitForExistence(timeout: 10), "Tapping the row did not open the next screen")
    }

    /// Leaves search mode so the keyboard goes away and the tab bar shows again.
    @MainActor
    private func endSearch(_ app: XCUIApplication) {
        let labels = ["Cancel", "Close", "xmark", "Dismiss"]
        let button = app.buttons.matching(NSPredicate(format: "label IN %@ OR identifier IN %@", labels, labels)).firstMatch
        if button.exists && button.isHittable {
            button.tap()
            settle(1)
        }
        if app.keyboards.count > 0 {
            app.typeText("\n")
            settle(1)
        }
    }

    /// A short upward drag: scrolls a little and hides the keyboard.
    @MainActor
    private func nudge(_ app: XCUIApplication) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -60)))
    }

    /// Any element whose label or value contains `text`.
    @MainActor
    private func element(_ app: XCUIApplication, containing text: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", text, text))
            .firstMatch
    }

    /// A text field or multi-line text view found by its placeholder.
    @MainActor
    private func textInput(_ app: XCUIApplication, placeholder: String) -> XCUIElement {
        let field = app.textFields[placeholder]
        if field.exists { return field }
        let predicate = NSPredicate(format: "placeholderValue == %@ OR label == %@", placeholder, placeholder)
        let view = app.textViews.matching(predicate).firstMatch
        if view.exists { return view }
        return app.textFields.matching(predicate).firstMatch
    }

    @MainActor
    private func scrollUntilHittable(_ app: XCUIApplication, _ element: XCUIElement, maxSwipes: Int = 6) {
        var swipes = 0
        while !(element.exists && element.isHittable) && swipes < maxSwipes {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -260)))
            swipes += 1
        }
    }

    @MainActor
    private func goBack(_ app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
        settle()
    }

    @MainActor
    private func allowLocationIfAsked() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for label in ["Allow While Using App", "Allow Once", "Allow"] {
            let button = springboard.buttons[label]
            if button.waitForExistence(timeout: 2) {
                button.tap()
                return
            }
        }
    }

    @MainActor
    private func waitForDisappearance(_ element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    private func settle(_ seconds: TimeInterval = 1.5) {
        Thread.sleep(forTimeInterval: seconds)
    }

    @MainActor
    private func snap(_ name: String) {
        let screenshot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] {
            let url = URL(fileURLWithPath: dir).appendingPathComponent("\(name).png")
            try? screenshot.pngRepresentation.write(to: url)
        }
    }
}
