// swiftlint:disable all
// Generated using SwiftGen — https://github.com/SwiftGen/SwiftGen

#if os(macOS)
  import AppKit
#elseif os(iOS)
  import UIKit
#elseif os(tvOS) || os(watchOS)
  import UIKit
#endif
#if canImport(SwiftUI)
  import SwiftUI
#endif

// Deprecated typealiases
@available(*, deprecated, renamed: "ColorAsset.Color", message: "This typealias will be removed in SwiftGen 7.0")
public typealias AssetColorTypeAlias = ColorAsset.Color

// swiftlint:disable superfluous_disable_command file_length implicit_return

// MARK: - Asset Catalogs

// swiftlint:disable identifier_name line_length nesting type_body_length type_name
public enum Colors {
  public enum Background {
    public static let destructive = ColorAsset(name: "Background/Destructive")
    public static let primary = ColorAsset(name: "Background/Primary")
    public static let secondary = ColorAsset(name: "Background/Secondary")
    public static let tertiary = ColorAsset(name: "Background/Tertiary")
    public static let warning = ColorAsset(name: "Background/Warning")
  }
  public enum Border {
    public static let destructive = ColorAsset(name: "Border/Destructive")
    public static let primary = ColorAsset(name: "Border/Primary")
    public static let secondary = ColorAsset(name: "Border/Secondary")
    public static let tertiary = ColorAsset(name: "Border/Tertiary")
    public static let warning = ColorAsset(name: "Border/Warning")
  }
  public enum Button {
    public enum Background {
      public static let destructive = ColorAsset(name: "Button/Background/Destructive")
      public static let primary = ColorAsset(name: "Button/Background/Primary")
      public static let secondary = ColorAsset(name: "Button/Background/Secondary")
      public static let tertiary = ColorAsset(name: "Button/Background/Tertiary")
      public static let warning = ColorAsset(name: "Button/Background/Warning")
    }
    public enum Border {
      public static let destructive = ColorAsset(name: "Button/Border/Destructive")
      public static let primary = ColorAsset(name: "Button/Border/Primary")
      public static let secondary = ColorAsset(name: "Button/Border/Secondary")
      public static let tertiary = ColorAsset(name: "Button/Border/Tertiary")
      public static let warning = ColorAsset(name: "Button/Border/Warning")
    }
    public enum Foreground {
      public static let destructive = ColorAsset(name: "Button/Foreground/Destructive")
      public static let primary = ColorAsset(name: "Button/Foreground/Primary")
      public static let secondary = ColorAsset(name: "Button/Foreground/Secondary")
      public static let tertiary = ColorAsset(name: "Button/Foreground/Tertiary")
      public static let warning = ColorAsset(name: "Button/Foreground/Warning")
    }
  }
  public enum Card {
    public enum Background {
      public static let destructive = ColorAsset(name: "Card/Background/Destructive")
      public static let primary = ColorAsset(name: "Card/Background/Primary")
      public static let secondary = ColorAsset(name: "Card/Background/Secondary")
      public static let tertiary = ColorAsset(name: "Card/Background/Tertiary")
      public static let warning = ColorAsset(name: "Card/Background/Warning")
    }
    public enum Border {
      public static let destructive = ColorAsset(name: "Card/Border/Destructive")
      public static let primary = ColorAsset(name: "Card/Border/Primary")
      public static let secondary = ColorAsset(name: "Card/Border/Secondary")
      public static let tertiary = ColorAsset(name: "Card/Border/Tertiary")
      public static let warning = ColorAsset(name: "Card/Border/Warning")
    }
    public enum Foreground {
      public static let destructive = ColorAsset(name: "Card/Foreground/Destructive")
      public static let primary = ColorAsset(name: "Card/Foreground/Primary")
      public static let secondary = ColorAsset(name: "Card/Foreground/Secondary")
      public static let tertiary = ColorAsset(name: "Card/Foreground/Tertiary")
      public static let warning = ColorAsset(name: "Card/Foreground/Warning")
    }
  }
  public enum Field {
    public enum Background {
      public static let primary = ColorAsset(name: "Field/Background/Primary")
      public static let warning = ColorAsset(name: "Field/Background/Warning")
    }
    public enum Border {
      public static let primary = ColorAsset(name: "Field/Border/Primary")
      public static let warning = ColorAsset(name: "Field/Border/Warning")
    }
    public enum Foreground {
      public static let primary = ColorAsset(name: "Field/Foreground/Primary")
      public static let warning = ColorAsset(name: "Field/Foreground/Warning")
    }
    public enum Placeholder {
      public static let primary = ColorAsset(name: "Field/Placeholder/Primary")
      public static let warning = ColorAsset(name: "Field/Placeholder/Warning")
    }
  }
  public enum Text {
    public static let destructive = ColorAsset(name: "Text/Destructive")
    public static let inverse = ColorAsset(name: "Text/Inverse")
    public static let primary = ColorAsset(name: "Text/Primary")
    public static let secondary = ColorAsset(name: "Text/Secondary")
    public static let success = ColorAsset(name: "Text/Success")
    public static let tertiary = ColorAsset(name: "Text/Tertiary")
    public static let warning = ColorAsset(name: "Text/Warning")
  }
}
// swiftlint:enable identifier_name line_length nesting type_body_length type_name

// MARK: - Implementation Details

public final class ColorAsset {
  public fileprivate(set) var name: String

  #if os(macOS)
  public typealias Color = NSColor
  #elseif os(iOS) || os(tvOS) || os(watchOS)
  public typealias Color = UIColor
  #endif

  @available(iOS 11.0, tvOS 11.0, watchOS 4.0, macOS 10.13, *)
  public private(set) lazy var color: Color = {
    guard let color = Color(asset: self) else {
      fatalError("Unable to load color asset named \(name).")
    }
    return color
  }()

  #if os(iOS) || os(tvOS)
  @available(iOS 11.0, tvOS 11.0, *)
  public func color(compatibleWith traitCollection: UITraitCollection) -> Color {
    let bundle = BundleToken.bundle
    guard let color = Color(named: name, in: bundle, compatibleWith: traitCollection) else {
      fatalError("Unable to load color asset named \(name).")
    }
    return color
  }
  #endif

  #if canImport(SwiftUI)
  @available(iOS 13.0, tvOS 13.0, watchOS 6.0, macOS 10.15, *)
  public private(set) lazy var swiftUIColor: SwiftUI.Color = {
    SwiftUI.Color(asset: self)
  }()
  #endif

  fileprivate init(name: String) {
    self.name = name
  }
}

public extension ColorAsset.Color {
  @available(iOS 11.0, tvOS 11.0, watchOS 4.0, macOS 10.13, *)
  convenience init?(asset: ColorAsset) {
    let bundle = BundleToken.bundle
    #if os(iOS) || os(tvOS)
    self.init(named: asset.name, in: bundle, compatibleWith: nil)
    #elseif os(macOS)
    self.init(named: NSColor.Name(asset.name), bundle: bundle)
    #elseif os(watchOS)
    self.init(named: asset.name)
    #endif
  }
}

#if canImport(SwiftUI)
@available(iOS 13.0, tvOS 13.0, watchOS 6.0, macOS 10.15, *)
public extension SwiftUI.Color {
  init(asset: ColorAsset) {
    let bundle = BundleToken.bundle
    self.init(asset.name, bundle: bundle)
  }
}
#endif

// swiftlint:disable convenience_type
//private final class BundleToken {
//  static let bundle: Bundle = {
//    #if SWIFT_PACKAGE
//    return Bundle.module
//    #else
//    return Bundle(for: BundleToken.self)
//    #endif
//  }()
//}
// swiftlint:enable convenience_type
