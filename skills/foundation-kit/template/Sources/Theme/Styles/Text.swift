//
//  Text.swift
//

import SwiftUI

/// Text colors for copy sitting directly on a `PageColor` background.
/// Text inside a card, field or button uses that component's own foreground.
///
/// `primary`, `secondary` and `tertiary` are an emphasis ladder, not a surface
/// pairing: all three are legible on every `Background/<case>` in both light
/// and dark mode (minimum measured ratio 4.60:1).
///
/// `inverse` is fixed white in both modes, for copy laid over a solid brand
/// fill that does not invert.
///
/// `warning` and `destructive` are for message text on a matching tinted
/// background.
public enum TextType: String, CaseIterable {
    case primary = "Primary"
    case secondary = "Secondary"
    case tertiary = "Tertiary"
    case inverse = "Inverse"
    case warning = "Warning"
    case destructive = "Destructive"
    
    public var color: Color { Color("Text/\(rawValue)", bundle: BundleToken.bundle) }
}

/// Applies color and font for a given `TextColor`.
public struct AppTextStyle: ViewModifier {
    let type: TextType
    var font: AppFont = .verdana
    var size: CGFloat?
    var relativeTo: Font.TextStyle = .body
    
    public func body(content: Content) -> some View {
        content
            .foregroundStyle(type.color)
            .font(font.font(size: size ?? relativeTo.defaultSize, relativeTo: relativeTo))
    }
}

public extension View {
    /// Applies text coloring and font for the given semantic color.
    /// Defaults to Verdana; pass `font: .constantia` to override the family.
    /// `textStyle:` (e.g. `.largeTitle`, `.caption`) sets both a default point size
    /// matching that style and its Dynamic Type scaling curve — pass `size:` to
    /// override the point size while keeping that curve.
    func textStyle(
        _ type: TextType,
        font: AppFont = .verdana,
        size: CGFloat? = nil,
        textStyle: Font.TextStyle = .body
    ) -> some View {
        modifier(AppTextStyle(type: type, font: font, size: size, relativeTo: textStyle))
    }
}
