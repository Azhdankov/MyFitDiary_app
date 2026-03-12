import SwiftUI
import UIKit

extension Color {
    static let appBackground = Color(uiColor: UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor(red: 0.090, green: 0.082, blue: 0.071, alpha: 1) // warm dark
            : UIColor(red: 0.972, green: 0.961, blue: 0.941, alpha: 1) // warm off-white
    })

    static let appSecondaryBackground = Color(uiColor: UIColor { traitCollection in
        traitCollection.userInterfaceStyle == .dark
            ? UIColor(red: 0.141, green: 0.129, blue: 0.118, alpha: 1) // warm dark secondary
            : UIColor(red: 1.000, green: 0.992, blue: 0.976, alpha: 1) // warm white
    })

    static let appAccent = Color(uiColor: UIColor { _ in
        UIColor(red: 0.961, green: 0.725, blue: 0.541, alpha: 1) // #f5b98a
    })

    static let appText = Color.primary
    static let appSecondaryText = Color.secondary
}
