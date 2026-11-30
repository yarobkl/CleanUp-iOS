import SwiftUI

// Official approved CleanUp V1 palette (November 2026 reference).
enum C {
    static let accent = Color(red: 0.322, green: 0.392, blue: 0.922)    // #5264EB
    static let accentLight = Color(red: 0.72, green: 0.74, blue: 0.97)
    static let delete = Color(red: 0.788, green: 0.239, blue: 0.624)   // #C93D9F
    static let red = Color(red: 0.93, green: 0.18, blue: 0.32)
    static let green = Color(red: 0.13, green: 0.53, blue: 0.36)       // #218B5B
    // Exact neutral tokens from the approved visual reference.
    static let background = adaptive(light: 0xF7F6FA, dark: 0x0C0D12)
    static let surface = adaptive(light: 0xFFFFFF, dark: 0x191822)
    static let secondarySurface = adaptive(light: 0xEFF1F5, dark: 0x2A2731)
    static let ink = adaptive(light: 0x15171E, dark: 0xF5F6FA)
    static let muted = adaptive(light: 0x626875, dark: 0xADB1BC)
    static let border = adaptive(light: 0xE7E9EE, dark: 0x333640)

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xff) / 255,
                           green: CGFloat((hex >> 8) & 0xff) / 255,
                           blue: CGFloat(hex & 0xff) / 255,
                           alpha: 1)
        })
    }
}

struct PrimaryButton: View {
    let title: String
    var symbol: String? = nil
    var destructive: Bool = false
    var enabled = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Spacer(minLength: 18)
                Text(title).font(.system(size: 16, weight: .semibold))
                if let symbol { Image(systemName: symbol).font(.system(size: 17, weight: .semibold)) }
                Spacer(minLength: 18)
            }
            .foregroundStyle(.white)
            .frame(height: 56)
            .background(LinearGradient(colors: destructive ? [C.red, C.delete] : [Color(red:0.43,green:0.47,blue:1), C.accent], startPoint: .topLeading, endPoint: .bottomTrailing))
            .clipShape(Capsule())
            .shadow(color: (destructive ? C.red : C.accent).opacity(0.22), radius: 12, y: 5)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.45)
        .accessibilityIdentifier("cta_\(title)")
    }
}

struct SoftPanel<Content: View>: View {
    var padding: CGFloat = 18
    @ViewBuilder var content: () -> Content
    var body: some View {
        content()
            .padding(padding)
            .background(C.surface, in: RoundedRectangle(cornerRadius: 25, style: .continuous))
            .shadow(color: .black.opacity(0.035), radius: 16, y: 4)
    }
}

struct LabelValueRow: View {
    let icon: String
    let title: String
    let value: String
    var color: Color = C.accent
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 16, weight: .medium))
                .foregroundStyle(color).frame(width: 23)
            Text(title).font(.system(size: 13))
            Spacer()
            Text(value).font(.system(size: 13, weight: .semibold)).monospacedDigit()
        }
    }
}

struct ScreenFrame<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        ZStack {
            C.background.ignoresSafeArea()
            VStack(spacing: 0) { content() }
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
}

struct HeaderBar: View {
    let title: String
    var back: (() -> Void)? = nil
    var trailing: (() -> Void)? = nil
    var trailingSymbol: String = "ellipsis"
    var body: some View {
        HStack {
            if let back {
                Button(action: back) {
                    Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold))
                        .frame(width: 44, height: 44)
                }.accessibilityLabel("Retour")
            } else { Color.clear.frame(width: 44, height: 44) }
            Spacer()
            Text(title).font(.system(size: 16, weight: .semibold))
            Spacer()
            if let trailing {
                Button(action: trailing) {
                    Image(systemName: trailingSymbol).font(.system(size: 18))
                        .frame(width: 44, height: 44)
                }.accessibilityLabel(trailingSymbol == "gearshape" ? "Réglages" : "Options")
            } else { Color.clear.frame(width: 44, height: 44) }
        }
        .foregroundStyle(C.ink)
        .padding(.horizontal, 10)
    }
}

struct RoundSymbol: View {
    let symbol: String
    let foreground: Color
    let background: Color
    var size: CGFloat = 54
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(foreground)
            .frame(width: size, height: size)
            .background(background, in: Circle())
    }
}

struct LocalPrivacyNote: View {
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "lock.shield").font(.system(size: 19, weight: .medium))
            VStack(alignment: .leading, spacing: 3) {
                Text("Votre photothèque reste privée.").font(.system(size: 12, weight: .semibold))
                Text("Le tri s’effectue uniquement sur votre iPhone.")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }
}

extension MediaCategory {
    var tint: Color {
        switch self {
        case .screenshots: C.accent
        case .similar: Color(red: 0.49, green: 0.34, blue: 0.73)
        case .largeVideos: Color(red: 0.34, green: 0.39, blue: 0.68)
        }
    }
}

struct CategorySurface: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let category: MediaCategory
    let motion: Namespace.ID

    var body: some View {
        if reduceMotion {
            surface
        } else {
            surface.matchedGeometryEffect(id: category, in: motion)
        }
    }

    private var surface: some View {
        RoundedRectangle(cornerRadius: 24)
            .fill(C.surface)
            .overlay {
                RoundedRectangle(cornerRadius: 24)
                    .strokeBorder(category.tint.opacity(0.14), lineWidth: 1)
            }
            .shadow(color: category.tint.opacity(0.09), radius: 11, x: 0, y: 5)
    }
}
