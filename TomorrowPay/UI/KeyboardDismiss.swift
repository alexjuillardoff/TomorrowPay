import SwiftUI
import UIKit

/// Delegate partagé autorisant le tap « fermer clavier » à cohabiter avec les
/// autres gestes (scroll, tap de bouton / de ligne), pour ne rien intercepter.
final class KeyboardTapDismisser: NSObject, UIGestureRecognizerDelegate {
    static let shared = KeyboardTapDismisser()

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
        true
    }
}

extension UIApplication {
    /// Installe (une seule fois par fenêtre) un tap global qui referme le clavier
    /// au toucher hors d'un champ, **sans** intercepter les autres interactions
    /// (`cancelsTouchesInView = false`). Approche native et invisible, préférée à
    /// une barre d'accessoires au-dessus du clavier numérique.
    ///
    /// À rejouer quand de nouvelles fenêtres apparaissent (cold launch, sheet,
    /// retour au premier plan) — l'appel est idempotent.
    func installTapToDismissKeyboard() {
        let recognizerName = "tp.tapToDismiss"
        for scene in connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                let alreadyInstalled = window.gestureRecognizers?
                    .contains { $0.name == recognizerName } ?? false
                if alreadyInstalled { continue }

                let tap = UITapGestureRecognizer(target: window, action: #selector(UIView.endEditing))
                tap.name = recognizerName
                tap.cancelsTouchesInView = false
                tap.delegate = KeyboardTapDismisser.shared
                window.addGestureRecognizer(tap)
            }
        }
    }
}
