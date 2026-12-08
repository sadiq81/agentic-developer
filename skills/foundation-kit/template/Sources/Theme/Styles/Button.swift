//
//  Button.swift
//

import SwiftUI

/// Solid button fills. Maps to `Button/Background|Border|Foreground/<case>`.
///
/// No `warning`: a warning is something the UI reports, not something you tap.
public enum ButtonType: String, CaseIterable {
    case primary = "Primary"
    case secondary = "Secondary"
    case tertiary = "Tertiary"
    case warning = "Warning"
    case destructive = "Destructive"
    
    public var background: Color { Color("Button/Background/\(rawValue)", bundle: BundleToken.bundle) }
    public var border: Color { Color("Button/Border/\(rawValue)", bundle: BundleToken.bundle) }
    public var foreground: Color { Color("Button/Foreground/\(rawValue)", bundle: BundleToken.bundle) }
}

/// Applies background, border, padding, font, and foreground color for a given `ButtonColor`.
public struct AppButtonStyle: ButtonStyle {
    let type: ButtonType
    var font: AppFont
    var size: CGFloat
    var weight: Font.Weight
    
    @Environment(\.isEnabled)
    private var isEnabled
    
    public init(type: ButtonType, font: AppFont = .verdana, size: CGFloat = 17, weight: Font.Weight = .bold) {
        self.type = type
        self.font = font
        self.size = size
        self.weight = weight
    }
    
    public func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.label
        }
        .frame(maxWidth: .infinity)
        .frame(height: 48)
        .font(font.font(size: size))
        .fontWeight(weight)
        .padding(.horizontal, 16)
        .foregroundStyle(type.foreground)
        .background(type.background, in: .capsule)
        .overlay(Capsule().stroke(type.border, lineWidth: 1))
        .scaleEffect(configuration.isPressed ? 0.97 : 1)
        .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
        .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

public extension ButtonStyle where Self == AppButtonStyle {
    static var primary: AppButtonStyle { AppButtonStyle(type: .primary) }
    static var secondary: AppButtonStyle { AppButtonStyle(type: .secondary) }
    static var tertiary: AppButtonStyle { AppButtonStyle(type: .tertiary) }
    static var warning: AppButtonStyle { AppButtonStyle(type: .warning) }
    static var destructive: AppButtonStyle { AppButtonStyle(type: .destructive) }
}

public struct ThemeButtonStyle: ButtonStyle {
    
    let foregroundColor: Color
    let backgroundColor: Color
    
    public init(foregroundColor: Color = .white, backgroundColor: Color) {
        self.foregroundColor = foregroundColor
        self.backgroundColor = backgroundColor
    }
    
    public func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.label
        }
        .frame(maxWidth: .infinity)
        .frame(height: 48)
        .font(AppFont.verdana.font(size: 17))
        .fontWeight(.bold)
        .padding(.horizontal, 16)
        .foregroundStyle(foregroundColor)
        .background(backgroundColor, in: .capsule)
//        .overlay(Capsule().stroke(type.border, lineWidth: 1))
        .scaleEffect(configuration.isPressed ? 0.97 : 1)
//        .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
        .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
