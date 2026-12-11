import XCTest

final class TestAppUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = true

        app = XCUIApplication()
        app.launch()
    }

    func testStartFlowSuccess() throws {
        tapOnButton("StartFlowSuccess")
        expectNonEmptyAccessToken()
        expectNonEmptyClaims()
        expectEmptyError()
    }

    func testStartFlowWrongDomain() throws {
        tapOnButton("StartFlowWrongDomain", opensSignInPrompt: false)
        expectEmptyAccessToken()
        expectEmptyClaims()
        expectNonEmptyError(
            msg: "Non-200 HTTP response (404) fetching discovery document 'http://example.com/.well-known/openid-configuration'."
        )
    }

    func testStartFlowStepUpSuccess() throws {
        tapOnButton("StartFlowStepUp")
        tapContinueOnSignInPrompt()  // step-up session, tapOnButton handled the login one
        expectNonEmptyAccessToken()  // the new tokens replaced the old ones
        expectNonEmptyClaims()
        expectEmptyError()
    }

    func testStartFlowStepUpCancelled() throws {
        tapOnButton("StartFlowStepUp")
        tapCancelOnSignInPrompt()  // step-up session, tapOnButton handled the login one
        expectNonEmptyAccessToken()  // the existing session is untouched
        expectEmptyClaims()
        expectFor(regex: ".*org.openid.appauth.general error -3.*", labelId: "Error")
    }

    func testGetAccessTokenSuccess() throws {
        tapOnButton("GetAccessTokenSuccess")
        expectNonEmptyAccessToken()
        expectEmptyClaims()
        expectEmptyError()
    }

    func testGetAccessTokenUsingRefreshToken() throws {
        tapOnButton("GetAccessTokenUsingRefreshToken")
        expectNonEmptyAccessToken()
        expectEmptyClaims()
        expectEmptyError()
    }

    func testGetAccessTokenReturnsError() throws {
        tapOnButton("GetAccessTokenReturnsError", opensSignInPrompt: false)
        expectEmptyAccessToken()
        expectEmptyClaims()
        expectNonEmptyError(msg: "You have to perform a login before use this")
    }

    func testGetLastRetrievedClaimsSuccess() throws {
        tapOnButton("GetLastRetrievedClaimsSuccess")
        expectEmptyAccessToken()
        expectNonEmptyClaims()
        expectEmptyError()
    }

    func testGetLastRetrievedClaimsNull() throws {
        tapOnButton("GetLastRetrievedClaimsNull", opensSignInPrompt: false)
        expectEmptyAccessToken()
        expectEmptyClaims()
        expectEmptyError()
    }

    func testLogoutSuccess() throws {
        tapOnButton("LogoutSuccess")
        tapContinueOnSignInPrompt()  // logout session, tapOnButton handled the login one
        expectEmptyAccessToken()
        expectEmptyClaims()
        expectEmptyError()
    }

    func testLogoutNotAuthenticatedState() throws {
        tapOnButton("LogoutNotAuthenticatedState", opensSignInPrompt: false)
        expectEmptyAccessToken()
        expectEmptyClaims()
        expectEmptyError()
    }

    func testCheckAuthenticatedWithAuthenticatedState() throws {
        tapOnButton("CheckAuthenticatedWithAuthenticatedState")
        expectEmptyError()
        expectIsAuthenticatedTrue()
    }

    func testCheckAuthenticatedUsingRefreshToken() throws {
        tapOnButton("CheckAuthenticatedUsingRefreshToken")
        expectEmptyError()
        expectIsAuthenticatedTrue()
    }

    func testCheckAuthenticatedWithoutAuthenticatedState() throws {
        tapOnButton("CheckAuthenticatedWithoutAuthenticatedState", opensSignInPrompt: false)
        expectEmptyError()
        expectIsAuthenticatedFalse()
    }

    // MARK: - HELPER FUNCTIONS

    /// Taps the button. When `opensSignInPrompt` is `true`, the button starts a web authentication session, so this
    /// also waits for the system sign-in prompt and taps "Continue" on it.
    private func tapOnButton(_ buttonName: String, opensSignInPrompt: Bool = true) {
        app.buttons[buttonName].tap()
        if opensSignInPrompt {
            tapContinueOnSignInPrompt()
        }
    }

    /// Waits for and taps "Continue" on the system "Wants to Use ... to Sign In" prompt that every web authentication
    /// session (login, step-up and logout alike) shows.
    private func tapContinueOnSignInPrompt(timeout: TimeInterval = 10) {
        let continueButton = XCUIApplication(
            bundleIdentifier: "com.apple.springboard"
        ).buttons["Continue"]
        guard continueButton.waitForExistence(timeout: timeout) else {
            XCTFail(
                "The sign-in prompt did not appear within \(timeout) seconds"
            )
            return
        }
        continueButton.tap()
    }

    /// Taps "Cancel" on the same system prompt as `tapContinueOnSignInPrompt`.
    private func tapCancelOnSignInPrompt(timeout: TimeInterval = 10) {
        let cancelButton = XCUIApplication(
            bundleIdentifier: "com.apple.springboard"
        ).buttons["Cancel"]
        guard cancelButton.waitForExistence(timeout: timeout) else {
            XCTFail(
                "The sign-in prompt did not appear within \(timeout) seconds"
            )
            return
        }
        cancelButton.tap()
    }

    private func expectNonEmptyAccessToken() {
        expectFor(text: "No access token", labelId: "AccessToken", not: true)
        expectFor(regex: #"[a-zA-Z0-9\-_\.]+"#, labelId: "AccessToken")
    }

    private func expectNonEmptyClaims() {
        expectFor(regex: ".+http://localhost:8080/default.+", labelId: "Claims")
    }

    private func expectNonEmptyError(msg: String) {
        expectFor(text: msg, labelId: "Error")
    }

    private func expectEmptyError() {
        expectFor(text: "No error", labelId: "Error")
    }

    private func expectEmptyAccessToken() {
        expectFor(text: "No access token", labelId: "AccessToken")
    }

    private func expectEmptyClaims() {
        expectFor(text: "No claims", labelId: "Claims")
    }

    private func expectIsAuthenticatedFalse() {
        expectFor(text: "false", labelId: "IsAuthenticated")
    }

    private func expectIsAuthenticatedTrue() {
        expectFor(text: "true", labelId: "IsAuthenticated")
    }

    /// Waits until the label is exposed by the app. Labels with an empty text are not in the accessibility tree, and
    /// the whole app is hidden while a web authentication session is presented, so this returns once the flow has
    /// finished and the label has been set.
    private func waitForLabel(_ labelId: String, timeout: TimeInterval = 20) -> XCUIElement? {
        let label = app.staticTexts[labelId]
        guard label.waitForExistence(timeout: timeout) else {
            XCTFail("The \"\(labelId)\" label did not appear within \(timeout) seconds")
            return nil
        }
        return label
    }

    private func expectFor(regex: String, labelId: String) {
        guard let label = waitForLabel(labelId) else { return }
        let predicate = NSPredicate(format: "label MATCHES %@", regex)
        expectation(for: predicate, evaluatedWith: label)
        waitForExpectations(timeout: 5)
    }

    private func expectFor(text: String, labelId: String, not: Bool = false) {
        guard let label = waitForLabel(labelId) else { return }
        var predicate: NSPredicate
        if not {
            predicate = NSPredicate(format: "NOT label == %@", text)
        } else {
            predicate = NSPredicate(format: "label == %@", text)
        }
        expectation(for: predicate, evaluatedWith: label)
        waitForExpectations(timeout: 5)
    }
}
