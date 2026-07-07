import Foundation
import os

/// Logger minimal — no-op en release, s'appuie sur `os.Logger` en debug.
/// On n'utilise jamais `print()` (cf. conventions RideXplorers).
enum Log {
    private static let logger = Logger(subsystem: "com.tomorrowpay.app", category: "app")

    static func debug(_ message: @autoclosure () -> String) {
        #if DEBUG
        let text = message()
        logger.debug("\(text, privacy: .public)")
        #endif
    }

    static func error(_ message: @autoclosure () -> String) {
        let text = message()
        logger.error("\(text, privacy: .public)")
    }
}
