//
//  Field.swift
//

import SwiftUI

/// Form input variants. Maps to `Field/Background|Border|Foreground|Placeholder/<case>`.
///
/// Only two, because a field is either accepting input or flagging it —
/// `.warning` replaces the old `isWarning:` flag: `.fieldStyle(isValid ? .primary : .warning)`.
public enum FieldStyle: String, CaseIterable {
    case primary = "Primary"
    case warning = "Warning"
    
    public var background: Color { Color("Field/Background/\(rawValue)", bundle: BundleToken.bundle) }
    public var border: Color { Color("Field/Border/\(rawValue)", bundle: BundleToken.bundle) }
    public var foreground: Color { Color("Field/Foreground/\(rawValue)", bundle: BundleToken.bundle) }
    public var placeholder: Color { Color("Field/Placeholder/\(rawValue)", bundle: BundleToken.bundle) }
}

/// What `AppFieldStyle` applied, published to its content so a custom field view
/// (e.g. one with a floating placeholder) can lay out against it without
/// hardcoding any of it.
public struct FieldMetrics: Equatable {
    public var style: FieldStyle = .primary
    public var font: AppFont = .verdana
    public var size: CGFloat = 16
    public var padding: CGFloat = 14
}

private struct FieldMetricsKey: EnvironmentKey {
    static let defaultValue = FieldMetrics()
}

public extension EnvironmentValues {
    var fieldMetrics: FieldMetrics {
        get { self[FieldMetricsKey.self] }
        set { self[FieldMetricsKey.self] = newValue }
    }
}

/// Rects to cut out of the border.
struct FieldNotchKey: PreferenceKey {
    static let defaultValue: [CGRect] = []
    
    static func reduce(value: inout [CGRect], nextValue: () -> [CGRect]) {
        value.append(contentsOf: nextValue())
    }
}

public extension View {
    /// Cuts gaps in the enclosing `fieldStyle` border.
    ///
    /// A floating label uses this instead of painting a chip over the line: the
    /// gap shows whatever is actually behind it — the page above the border,
    /// the field fill below — so the field works on any background.
    ///
    /// Rects are in the styled field's own coordinate space: the origin is the
    /// top-left of the bordered box, so a label centred on the top edge has a
    /// negative `y`. Pass them explicitly rather than taking bounds from the
    /// view, because a label positioned with `offset` reports its layout
    /// position, not where it is drawn.
    func fieldNotch(_ rects: [CGRect]) -> some View {
        preference(key: FieldNotchKey.self, value: rects)
    }
}

/// Applies background, border, padding, and font for a form input.
public struct AppFieldStyle: ViewModifier {
    var style: FieldStyle = .primary
    var cornerRadius: CGFloat = 10
    var font: AppFont = .verdana
    var size: CGFloat = 16
    var padding: CGFloat = 14
    
    public func body(content: Content) -> some View {
        content
            .padding(padding)
        // The border is masked by whatever the content claimed with
        // `fieldNotch()`, which is how FloatingTextField's label sits on
        // the line without painting over it.
            .backgroundPreferenceValue(FieldNotchKey.self) { notches in
                GeometryReader { proxy in
                    shape.fill(style.background)
                        .overlay(
                            shape.strokeBorder(style.border, lineWidth: 1)
                                .mask { mask(notches, in: proxy.size) }
                        )
                }
            }
            .foregroundStyle(style.foreground)
            .font(font.font(size: size))
            .tint(style.foreground)
            .environment(\.fieldMetrics, FieldMetrics(style: style, font: font, size: size, padding: padding))
    }
    
    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius)
    }
    
    /// Opaque everywhere except the claimed rects. Even-odd filling makes the
    /// overlapping rects cancel out, which is more predictable than punching
    /// holes with a blend mode.
    private func mask(_ notches: [CGRect], in size: CGSize) -> some View {
        Path { path in
            path.addRect(CGRect(origin: .zero, size: size))
            notches.forEach { path.addRect($0) }
        }
        .fill(style: FillStyle(eoFill: true))
    }
}

public extension View {
    /// Applies form-field styling (padding, background, border, font).
    /// Defaults to Verdana; pass `font: .constantia` to override.
    func fieldStyle(
        _ style: FieldStyle = .primary,
        cornerRadius: CGFloat = 10,
        font: AppFont = .verdana,
        size: CGFloat = 16,
        padding: CGFloat = 14
    ) -> some View {
        modifier(AppFieldStyle(style: style, cornerRadius: cornerRadius, font: font, size: size, padding: padding))
    }
}
