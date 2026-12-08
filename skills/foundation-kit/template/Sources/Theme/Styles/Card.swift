//
//  Card.swift
//

import SwiftUI

/// Card variants. Maps to `Card/Background|Border|Foreground/<case>`.
///
/// All five are tinted surfaces with an accent border, never solid fills —
/// `warning` and `destructive` included. For a solid semantic fill, use a button.
public enum CardType: String, CaseIterable {
    
    case primary = "Primary"
    case secondary = "Secondary"
    case tertiary = "Tertiary"
    case warning = "Warning"
    case destructive = "Destructive"
    
    public var background: Color { Color("Card/Background/\(rawValue)", bundle: BundleToken.bundle) }
    public var border: Color { Color("Card/Border/\(rawValue)", bundle: BundleToken.bundle) }
    public var foreground: Color { Color("Card/Foreground/\(rawValue)", bundle: BundleToken.bundle) }
}

/// Applies background, border, corner radius, font, and foreground color for a given `CardColor`.
public struct AppCardStyle: ViewModifier {
    let type: CardType
    var cornerRadius: CGFloat = 12
    var font: AppFont = .verdana
    var size: CGFloat = 17
    
    public func body(content: Content) -> some View {
        content
            .padding()
            .background(type.background, in: .rect(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(type.border, lineWidth: 1)
            )
            .foregroundStyle(type.foreground)
            .font(font.font(size: size))
    }
}

public extension View {
    /// Applies card styling (padding, background, border, corner radius, font, foreground).
    /// Defaults to Verdana; pass `font: .constantia` to override.
    func cardStyle(_ type: CardType, cornerRadius: CGFloat = 12, font: AppFont = .verdana, size: CGFloat = 17) -> some View {
        modifier(AppCardStyle(type: type, cornerRadius: cornerRadius, font: font, size: size))
    }
}
