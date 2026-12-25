#if os(macOS)
import CoreText
#endif
import SwiftUI

enum KLTColor {
    static let inkStrong = Color(hex: 0x142A36)
    static let ink = Color(hex: 0x304854)
    static let inkMuted = Color(hex: 0x667B84)
    static let navy = Color(hex: 0x193A4A)
    static let accent = Color(hex: 0x007F92)
    static let accentPressed = Color(hex: 0x006C7D)
    static let accentSoft = Color(hex: 0xD9F0F3)
    static let surface = Color(hex: 0xF7F9F9)
    static let surfaceRaised = Color(hex: 0xFFFFFF)
    static let surfaceTint = Color(hex: 0xEDF3F4)
    static let canvas = Color(hex: 0xDBE3E5)
    static let divider = Color(hex: 0x9FB1B8)
    static let line = Color(hex: 0xC9D4D8)
    static let success = Color(hex: 0x18745F)
    static let warning = Color(hex: 0xA35F15)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

extension Font {
    static func plexSans(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let name: String
        if weight == .bold {
            name = "IBMPlexSans-Bold"
        } else if weight == .semibold {
            name = "IBMPlexSans-SemiBold"
        } else {
            name = "IBMPlexSans-Regular"
        }
        return .custom(name, size: size, relativeTo: size >= 18 ? .title3 : (size >= 12 ? .body : .caption))
    }

    static func plexMono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom(
            weight == .semibold ? "IBMPlexMono-SemiBold" : "IBMPlexMono-Regular",
            size: size,
            relativeTo: size >= 12 ? .body : .caption
        )
    }
}

#if os(macOS)
enum FontCatalog {
    static func registerBundledFonts() {
        guard let resources = Bundle.main.resourceURL else { return }
        guard let enumerator = FileManager.default.enumerator(
            at: resources,
            includingPropertiesForKeys: nil
        ) else {
            return
        }

        for case let url as URL in enumerator where ["ttf", "otf"].contains(url.pathExtension.lowercased()) {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

#endif

struct PrimaryActionButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.plexSans(12, weight: .semibold))
            .foregroundStyle(isEnabled ? Color.white : KLTColor.inkMuted)
            .padding(.horizontal, 12)
            .frame(minHeight: 32)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(backgroundColor(configuration: configuration))
            )
            .shadow(color: KLTColor.accent.opacity(isEnabled ? 0.18 : 0), radius: 6, y: 3)
    }

    private func backgroundColor(configuration: Configuration) -> Color {
        guard isEnabled else { return KLTColor.surfaceTint }
        return configuration.isPressed ? KLTColor.accentPressed : KLTColor.accent
    }
}

struct SecondaryActionButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.plexSans(12, weight: .semibold))
            .foregroundStyle(isEnabled ? KLTColor.inkStrong : KLTColor.inkMuted)
            .padding(.horizontal, 11)
            .frame(minHeight: 32)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(configuration.isPressed ? KLTColor.surfaceTint : KLTColor.surfaceRaised)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(KLTColor.divider.opacity(isEnabled ? 1 : 0.5), lineWidth: 1)
            )
    }
}

/// One material behind the group. Individual buttons retain their own focus,
/// hit area and press feedback, including when the group switches to opaque.
struct ZoomControlGroup<Content: View>: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @ViewBuilder let content: (Color) -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        Group {
            if #available(macOS 26, iOS 26, *), !reduceTransparency, contrast != .increased {
                controls(divider: KLTColor.divider)
                    .glassEffect(.regular, in: shape)
            } else {
                controls(divider: KLTColor.inkMuted)
                    .background(KLTColor.surfaceRaised, in: shape)
                    .overlay {
                        shape.strokeBorder(KLTColor.ink, lineWidth: 1.5)
                            .allowsHitTesting(false).accessibilityHidden(true)
                    }
            }
        }
        .environment(\.colorScheme, .light)
    }

    private func controls(divider: Color) -> some View {
        content(divider)
            .foregroundStyle(KLTColor.inkStrong)
            .font(.plexSans(12, weight: .semibold))
            .buttonStyle(ZoomButtonStyle())
    }
}

struct ZoomPercentage: View {
    let percent: Int

    var body: some View {
        ZStack {
            Text(verbatim: "1000%").hidden().accessibilityHidden(true)
            Text(verbatim: "\(percent)%")
                .accessibilityLabel("Zoom \(percent) percent")
        }
        .fixedSize()
    }
}

struct ZoomDivider: View {
    let color: Color
    let height: CGFloat

    var body: some View {
        Rectangle().fill(color).frame(width: 1, height: height)
            .allowsHitTesting(false).accessibilityHidden(true)
    }
}

private struct ZoomButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(Rectangle())
            .modifier(ZoomFeedback(pressed: configuration.isPressed))
    }
}

private struct ZoomFeedback: ViewModifier {
    let pressed: Bool
    @State private var hovering = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let strength = enabled ? (pressed ? 0.16 : (hovering ? 0.11 : 0)) : 0
        content
            .foregroundStyle(enabled ? KLTColor.inkStrong : KLTColor.inkMuted)
            .background {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(KLTColor.navy.opacity(strength))
                    .allowsHitTesting(false).accessibilityHidden(true)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: strength)
            }
            .onHover { hovering = $0 }
    }
}
