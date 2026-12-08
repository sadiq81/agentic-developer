//
//  AppSegmentedPicker.swift
//  FoundationKit
//
//  Created by Tommy Sadiq Hinrichsen on 09/09/2026.
//


//
//  SegmentedPicker.swift
//

import SwiftUI

/// Segmented control matching `AppButtonStyle`.
/// Selected segment uses the `Button/…/<case>` colors; the track uses the border.
public struct AppSegmentedPicker<Value: Hashable, Label: View>: View {
    
    let values: [Value]
    @Binding var selection: Value
    var type: ButtonType = .primary
    var font: AppFont = .verdana
    var size: CGFloat = 15
    var weight: Font.Weight = .bold
    @ViewBuilder let label: (Value) -> Label

    @Namespace private var namespace

    @Environment(\.isEnabled)
    private var isEnabled

    public init(
        _ values: [Value],
        selection: Binding<Value>,
        type: ButtonType = .primary,
        font: AppFont = .verdana,
        size: CGFloat = 15,
        weight: Font.Weight = .bold,
        @ViewBuilder label: @escaping (Value) -> Label
    ) {
        self.values = values
        self._selection = selection
        self.type = type
        self.font = font
        self.size = size
        self.weight = weight
        self.label = label
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(values, id: \.self) { value in
                let isSelected = value == selection

                label(value)
                    .font(font.font(size: size))
                    .fontWeight(weight)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .foregroundStyle(isSelected ? type.foreground : type.border)
                    .background {
                        if isSelected {
                            Capsule()
                                .fill(type.background)
                                .matchedGeometryEffect(id: "selection", in: namespace)
                        }
                    }
                    .contentShape(Capsule())
                    .onTapGesture { selection = value }
            }
        }
        .padding(4)
        .background(Capsule().stroke(type.border, lineWidth: 1))
        .opacity(isEnabled ? 1 : 0.4)
        .animation(.easeOut(duration: 0.15), value: selection)
        .accessibilityRepresentation {
            Picker("", selection: $selection) {
                ForEach(values, id: \.self) { label($0).tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }
}
