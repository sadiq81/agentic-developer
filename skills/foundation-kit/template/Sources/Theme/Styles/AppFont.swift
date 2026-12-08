//
//  AppFont.swift
//

import SwiftUI
import UIKit

/// App-wide font family, applied by default to text and button styles.
/// Override per-call to switch to `.constantia`.
public enum AppFont: String {
    case verdana = "Verdana"
    case constantia = "Constantia"
}

public extension AppFont {
    /// A `Font` for this family at the given size, scaling with Dynamic Type.
    func font(size: CGFloat, relativeTo textStyle: Font.TextStyle = .body) -> Font {
        .custom(rawValue, size: size, relativeTo: textStyle)
    }
    
    /// A `UIFont` for this family at the given size, scaling with Dynamic Type.
    func uiFont(size: CGFloat, relativeTo textStyle: UIFont.TextStyle = .body) -> UIFont {
        let font = UIFont(name: rawValue, size: size) ?? .systemFont(ofSize: size)
        return UIFontMetrics(forTextStyle: textStyle).scaledFont(for: font)
    }
    
    /// Text attributes that visually approximate a weight between Regular and Bold,
    /// via negative stroke width, for families like Verdana/Constantia that have no
    /// real Medium/Semibold face. `strokeWidth` is a percentage of point size —
    /// around -2 reads as Medium, -4 as Semibold; tune by eye per font/size.
    /// For an actual heavier face, use `.bold` instead.
    func attributes(size: CGFloat, strokeWidth: CGFloat = 0) -> [NSAttributedString.Key: Any] {
        [.font: uiFont(size: size), .strokeWidth: strokeWidth]
    }
}

public extension UIFont {
    /// This font with the bold trait applied, if the family has a bold face.
    var bold: UIFont {
        guard let descriptor = fontDescriptor.withSymbolicTraits(
            fontDescriptor.symbolicTraits.union(.traitBold)
        ) else { return self }
        return UIFont(descriptor: descriptor, size: pointSize)
    }
}

public extension Font.TextStyle {
    /// Apple's standard point size for this text style at the default Dynamic Type setting.
    var defaultSize: CGFloat {
        switch self {
            case .largeTitle: return 34
            case .title: return 28
            case .title2: return 22
            case .title3: return 20
            case .headline, .body: return 17
            case .callout: return 16
            case .subheadline: return 15
            case .footnote: return 13
            case .caption: return 12
            case .caption2: return 11
            @unknown default: return 17
        }
    }
}
