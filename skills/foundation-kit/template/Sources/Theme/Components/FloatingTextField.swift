//
//  FloatingTextField.swift
//  sybapp
//
//  Created by Tommy Sadiq Hinrichsen on 08/09/2026.
//

import SwiftUI

/// A text field whose placeholder slides from the caret up onto the border.
///
/// Concerned only with the placeholder's position. Fill, border, corner radius,
/// padding, font and tint come from `fieldStyle`, applied by the caller and
/// read back through `\.fieldMetrics`:
///
/// ```swift
/// FloatingTextField("Email", text: $email, leftIcon: "envelope")
///     .fieldStyle(isValid ? .primary : .warning)
/// ```
public struct FloatingTextField: View {
    
    /// Held as `Text` so the localized and verbatim inits can share one body.
    private let title: Text
    @Binding private var text: String
    
    private let leftIcon: String?
    private let rightIcon: String?
    private let onRightIcon: (() -> Void)?
    
    @Environment(\.fieldMetrics) private var metrics
    @FocusState private var isFocused: Bool
    @State private var rowHeight: CGFloat = 20
    @State private var labelSize: CGSize = .zero
    
    private let iconSize: CGFloat = 18
    private let iconSpacing: CGFloat = 10
    private let floatingSize: CGFloat = 12
    private let labelDuration: TimeInterval = 0.2
    /// Breathing room either side of the label, and so the gap in the border is
    /// a little wider than the glyphs.
    private let chipInset: CGFloat = 4
    
    private var isFloating: Bool { isFocused || !text.isEmpty }
    private var restingScale: CGFloat { metrics.size / floatingSize }
    
    /// The placeholder is a localization key, looked up in the main bundle —
    /// same contract as `TextField(_:text:)`.
    public init(
        _ titleKey: LocalizedStringKey,
        text: Binding<String>,
        leftIcon: String? = nil,
        rightIcon: String? = nil,
        onRightIcon: (() -> Void)? = nil
    ) {
        self.init(title: Text(titleKey), text: text, leftIcon: leftIcon, rightIcon: rightIcon, onRightIcon: onRightIcon)
    }
    
    /// Takes the placeholder verbatim, for a string that is already localized
    /// or comes from data.
    ///
    /// Deliberately not an overload of the init above: a string literal defaults
    /// to `String`, so an overload would swallow every literal and render the
    /// key as-is. Naming it means literals can only reach the localized init.
    public init<S: StringProtocol>(
        verbatim title: S,
        text: Binding<String>,
        leftIcon: String? = nil,
        rightIcon: String? = nil,
        onRightIcon: (() -> Void)? = nil
    ) {
        self.init(title: Text(title), text: text, leftIcon: leftIcon, rightIcon: rightIcon, onRightIcon: onRightIcon)
    }
    
    private init(
        title: Text,
        text: Binding<String>,
        leftIcon: String?,
        rightIcon: String?,
        onRightIcon: (() -> Void)?
    ) {
        self.title = title
        self._text = text
        self.leftIcon = leftIcon
        self.rightIcon = rightIcon
        self.onRightIcon = onRightIcon
    }
    
    public var body: some View {
        HStack(spacing: iconSpacing) {
            if let leftIcon {
                icon(leftIcon)
            }
            
            ZStack(alignment: .leading) {
                // No placeholder here — `label` is the placeholder.
                TextField("", text: $text)
                    .focused($isFocused)
                    .accessibilityLabel(title) // the field itself carries no label
                    .background {
                        GeometryReader { proxy in
                            Color.clear
                                .onAppear { rowHeight = proxy.size.height }
                                .onChange(of: proxy.size.height) { _, height in rowHeight = height }
                        }
                    }
                
                label
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            if let rightIcon {
                if let onRightIcon {
                    Button(action: onRightIcon) { icon(rightIcon) }
                        .buttonStyle(.plain)
                } else {
                    icon(rightIcon)
                }
            }
        }
        .modifier(NotchProgress(progress: isFloating ? 1 : 0, rect: notch))
        .animation(notchAnimation, value: isFloating)
        .contentShape(.rect)
        .onTapGesture { isFocused = true }
    }
    
    /// One placeholder that moves and scales — never a cross-fade. Drawn at the
    /// floating size and scaled up when resting, so the size change animates as
    /// smoothly as the move. No chip is painted — `fieldNotch(_:)` cuts a gap
    /// in the border instead, so the field sits on any background.
    private var label: some View {
        title
            .font(metrics.font.font(size: floatingSize, relativeTo: .caption))
            .foregroundStyle(metrics.style.placeholder)
            .padding(.horizontal, chipInset)
            .background {
                GeometryReader { proxy in
                    Color.clear
                        .onAppear { labelSize = proxy.size }
                        .onChange(of: proxy.size) { _, size in labelSize = size }
                }
            }
            .scaleEffect(isFloating ? 1 : restingScale, anchor: .leading)
            .offset(x: isFloating ? floatingX : restingX, y: isFloating ? floatingY : 0)
            .animation(.easeInOut(duration: labelDuration), value: isFloating)
            .allowsHitTesting(false)
    }
    
    private func icon(_ name: String) -> some View {
        Image(systemName: name)
            .resizable()
            .scaledToFit()
            .frame(width: iconSize, height: iconSize)
            .foregroundStyle(metrics.style.placeholder)
    }
    
    // MARK: - Geometry
    //
    // All of it is relative to the text row: x = 0 is the caret, y = 0 its
    // centre. The style's padding is the only outside measurement needed, and
    // it arrives through the environment.
    
    /// Up onto the border: half the row, plus the padding above it.
    private var floatingY: CGFloat { -(rowHeight / 2 + metrics.padding) }
    
    /// Opening, the line withdraws ahead of the label so it never crosses it.
    /// Closing, it waits for the label to clear the border before sweeping back
    /// — otherwise it redraws straight through a placeholder still on its way
    /// down.
    private var notchAnimation: Animation {
        isFloating
        ? .easeOut(duration: labelDuration)
        : .easeIn(duration: labelDuration).delay(labelDuration * 0.75)
    }
    
    /// The gap to cut, in the bordered box's coordinates: centred on the top
    /// edge, and starting where the floated label starts. The icon inset drops
    /// out — the label shifts left by exactly what the HStack shifted it right.
    private var notch: CGRect {
        CGRect(
            x: metrics.padding - chipInset,
            y: -labelSize.height / 2,
            width: labelSize.width,
            height: labelSize.height
        )
    }
    
    /// Back to the field's content inset, i.e. level with the left icon.
    private var floatingX: CGFloat { -(leadingInset + chipInset) }
    
    /// At the caret, correcting for the chip inset growing with the label.
    private var restingX: CGFloat { -chipInset * restingScale }
    
    private var leadingInset: CGFloat { leftIcon == nil ? 0 : iconSize + iconSpacing }
}

/// Widens the gap from its leading edge, so the border line withdraws to the
/// right as the label arrives, and sweeps back left when it leaves.
///
/// The width has to be interpolated here rather than by animating the rect
/// itself: a preference value is delivered as-is, so only `animatableData` gets
/// a value per frame.
private struct NotchProgress: ViewModifier, Animatable {
    var progress: CGFloat
    var rect: CGRect
    
    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }
    
    func body(content: Content) -> some View {
        content.fieldNotch(progress > 0 ? [opening] : [])
    }
    
    private var opening: CGRect {
        CGRect(x: rect.minX, y: rect.minY, width: rect.width * progress, height: rect.height)
    }
}

#Preview {
    @Previewable @State var email = ""
    @Previewable @State var name = "Tommy"
    @Previewable @State var phone = "12 34 56"
    
    VStack(spacing: 24) {
        FloatingTextField("Email", text: $email, leftIcon: "envelope")
            .fieldStyle()
        
        FloatingTextField("Name", text: $name)
            .fieldStyle()
        
        FloatingTextField(
            "Phone",
            text: $phone,
            leftIcon: "phone",
            rightIcon: "checkmark.circle",
            onRightIcon: { print("verify") }
        )
        .fieldStyle(.warning)
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(PageColor.secondary.background)
}
