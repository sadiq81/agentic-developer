//
//  LinkButton.swift
//  FoundationKit
//
//  Created by Tommy Sadiq Hinrichsen on 09/09/2026.
//
import SwiftUI

/// Text-only button: no fill, no border, no fixed width or height.
/// Uses `Button/Foreground/<case>` for its color.
public struct LinkButtonStyle: ButtonStyle {
    let type: ButtonType
    var font: AppFont = .verdana
    var size: CGFloat = 17
    var weight: Font.Weight = .semibold
    var underline: Bool = true
    
    @Environment(\.isEnabled)
    private var isEnabled
    
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(font.font(size: size))
            .fontWeight(weight)
            .underline(underline)
            .foregroundStyle(type.foreground)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

public extension ButtonStyle where Self == LinkButtonStyle {
    
    static var link: LinkButtonStyle { LinkButtonStyle(type: .primary) }
    static func link(_ type: ButtonType) -> LinkButtonStyle { LinkButtonStyle(type: type) }
    
}
