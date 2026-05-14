//
//  DesignSystem.swift
//  Musicon
//
//  V2 Design System — Glass · 3D · Curves
//

import SwiftUI

// MARK: - Color Palette

extension Color {
    // Brand
    static let brandPrimary  = Color(hex: "#1A1A2E") // 깊은 네이비
    static let brandAccent   = Color(hex: "#E8A838") // 따뜻한 앰버
    static let brandSurface  = Color(hex: "#F7F5F0") // 크림 화이트

    // Legacy aliases (기존 코드 호환)
    static let primaryBlack  = Color(hex: "#1A1A2E")
    static let accentGold    = Color(hex: "#E8A838")

    // Surface
    static let surfaceCard   = Color(UIColor.systemBackground)
    static let surfaceSubtle = Color(hex: "#F2F0EB")
    static let borderLight   = Color(hex: "#E8E5DF")

    // Background (기존 호환)
    static let backgroundPrimary   = Color(UIColor.systemBackground)
    static let backgroundSecondary = Color(UIColor.secondarySystemBackground)
    static let surfaceColor        = Color(UIColor.tertiarySystemBackground)

    // Text
    static let textPrimary   = Color(hex: "#1A1A2E")
    static let textSecondary = Color(hex: "#6B6872")
    static let textTertiary  = Color(hex: "#A8A4B0")

    // Badge
    static let codeBlue       = Color(hex: "#4A90D9")
    static let tempoGreen     = Color(hex: "#2ECC71")
    static let signatureOrange = Color(hex: "#E8A838")

    // Functional
    static let successGreen   = Color(hex: "#2ECC71")
    static let warningAmber   = Color(hex: "#F39C12")
    static let destructiveRed = Color(hex: "#E74C3C")

    // Hex initializer
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// MARK: - Typography

extension Font {
    // Hero — 화면 대표 타이틀
    static let heroTitle    = Font.system(size: 32, weight: .bold,     design: .rounded)
    static let sectionTitle = Font.system(size: 20, weight: .bold,     design: .rounded)

    // Card
    static let cardTitle    = Font.system(size: 17, weight: .semibold, design: .rounded)
    static let cardSubtitle = Font.system(size: 14, weight: .regular,  design: .rounded)
    static let cardCaption  = Font.system(size: 12, weight: .medium,   design: .rounded)

    // Body
    static let bodyLarge    = Font.system(size: 17, weight: .regular)
    static let bodyMedium   = Font.system(size: 15, weight: .regular)
    static let bodySmall    = Font.system(size: 13, weight: .regular)
    static let bodyRegular  = Font.system(size: 15, weight: .regular)

    // Label
    static let labelLarge   = Font.system(size: 14, weight: .medium,   design: .rounded)
    static let labelMedium  = Font.system(size: 12, weight: .medium,   design: .rounded)
    static let labelSmall   = Font.system(size: 11, weight: .semibold, design: .rounded)

    // Legacy aliases
    static let displayLarge  = Font.system(size: 34, weight: .bold)
    static let displayMedium = Font.system(size: 28, weight: .bold)
    static let displaySmall  = Font.system(size: 24, weight: .semibold)
    static let titleLarge    = Font.system(size: 22, weight: .semibold, design: .rounded)
    static let titleMedium   = Font.system(size: 18, weight: .semibold, design: .rounded)
    static let titleSmall    = Font.system(size: 16, weight: .semibold, design: .rounded)
}

// MARK: - Spacing

enum Spacing {
    static let xs:  CGFloat = 4
    static let sm:  CGFloat = 8
    static let md:  CGFloat = 16
    static let lg:  CGFloat = 24
    static let xl:  CGFloat = 32
    static let xxl: CGFloat = 48
}

// MARK: - Corner Radius

enum CornerRadius {
    static let small:      CGFloat = 10
    static let medium:     CGFloat = 16
    static let large:      CGFloat = 20
    static let extraLarge: CGFloat = 28
    static let pill:       CGFloat = 100
}

// MARK: - Glass Effect

extension View {
    /// iOS 26+: 네이티브 Liquid Glass / iOS 17~25: ultraThinMaterial fallback
    @ViewBuilder
    func musicGlass(radius: CGFloat = CornerRadius.large) -> some View {
        if #available(iOS 26, *) {
            self.glassEffect(.regular, in: .rect(cornerRadius: radius))
        } else {
            self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius))
        }
    }

    /// 인터랙티브 Glass — 버튼/FAB용
    @ViewBuilder
    func musicGlassInteractive(in shape: some Shape = Circle()) -> some View {
        if #available(iOS 26, *) {
            self.glassEffect(.regular.interactive(), in: shape)
        } else {
            self.background(.thinMaterial, in: shape)
        }
    }
}

// MARK: - 3D & Shadow

extension View {
    /// 카드 3D 틸트 — 드래그/제스처 연동용
    func cardTilt(x: CGFloat = 0, y: CGFloat = 0) -> some View {
        self
            .rotation3DEffect(.degrees(y * 8), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
            .rotation3DEffect(.degrees(x * 8), axis: (x: 1, y: 0, z: 0), perspective: 0.4)
    }

    /// Ambient Shadow — 레이어드 그림자로 3D 깊이감 부여
    func ambientShadow(color: Color = .brandPrimary, intensity: CGFloat = 1.0) -> some View {
        self
            .shadow(color: color.opacity(0.10 * intensity), radius: 20, x: 0, y: 8)
            .shadow(color: color.opacity(0.05 * intensity), radius: 6,  x: 0, y: 2)
    }

    /// 카드 탭 스케일 애니메이션
    func cardPressEffect(isPressed: Bool) -> some View {
        self
            .scaleEffect(isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isPressed)
    }
}

// MARK: - Shapes

/// 물결 헤더 배경
struct WaveShape: Shape {
    var amplitude: CGFloat = 0.15

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.height * (1 - amplitude)))
        path.addCurve(
            to: CGPoint(x: rect.width, y: rect.height * (1 - amplitude * 0.5)),
            control1: CGPoint(x: rect.width * 0.35, y: rect.height * 1.05),
            control2: CGPoint(x: rect.width * 0.65, y: rect.height * 0.75)
        )
        path.addLine(to: CGPoint(x: rect.width, y: 0))
        path.addLine(to: CGPoint(x: 0, y: 0))
        path.closeSubpath()
        return path
    }
}

/// 비대칭 곡선 카드 배경 (상단 좌/우 radius 차별화)
struct AsymmetricCard: Shape {
    var topLeadingRadius: CGFloat = CornerRadius.large
    var topTrailingRadius: CGFloat = CornerRadius.medium
    var bottomRadius: CGFloat = CornerRadius.large

    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX + topLeadingRadius, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX - topTrailingRadius, y: rect.minY))
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX, y: rect.minY + topTrailingRadius),
                control: CGPoint(x: rect.maxX, y: rect.minY)
            )
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - bottomRadius))
            path.addQuadCurve(
                to: CGPoint(x: rect.maxX - bottomRadius, y: rect.maxY),
                control: CGPoint(x: rect.maxX, y: rect.maxY)
            )
            path.addLine(to: CGPoint(x: rect.minX + bottomRadius, y: rect.maxY))
            path.addQuadCurve(
                to: CGPoint(x: rect.minX, y: rect.maxY - bottomRadius),
                control: CGPoint(x: rect.minX, y: rect.maxY)
            )
            path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + topLeadingRadius))
            path.addQuadCurve(
                to: CGPoint(x: rect.minX + topLeadingRadius, y: rect.minY),
                control: CGPoint(x: rect.minX, y: rect.minY)
            )
        }
    }
}

// MARK: - Card Components

/// V2 기본 카드 — 리스트 셀 대체
struct MusicCard<Content: View>: View {
    let content: Content
    var shadowIntensity: CGFloat = 1.0

    init(shadowIntensity: CGFloat = 1.0, @ViewBuilder content: () -> Content) {
        self.shadowIntensity = shadowIntensity
        self.content = content()
    }

    var body: some View {
        content
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            .ambientShadow(intensity: shadowIntensity)
    }
}

/// 프레스 인터랙션 포함 카드
struct InteractiveMusicCard<Content: View>: View {
    let content: Content
    let action: () -> Void

    @State private var isPressed = false

    init(action: @escaping () -> Void, @ViewBuilder content: () -> Content) {
        self.action = action
        self.content = content()
    }

    var body: some View {
        Button(action: action) {
            content
                .background(Color.surfaceCard)
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                .ambientShadow()
        }
        .buttonStyle(CardButtonStyle())
    }
}

struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - FAB (Floating Action Button)

struct FloatingActionButton: View {
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 56, height: 56)
                .background(Color.brandAccent)
                .clipShape(Circle())
                .ambientShadow(color: .brandAccent, intensity: 1.5)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Legacy Button Styles

struct GoldButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.labelLarge)
            .foregroundStyle(.white)
            .padding(.horizontal, Spacing.lg)
            .padding(.vertical, Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.extraLarge)
                    .fill(Color.brandAccent)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Legacy Modifiers

struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.surfaceCard)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            .ambientShadow()
    }
}

struct IconButtonStyle: ViewModifier {
    let color: Color

    func body(content: Content) -> some View {
        content
            .font(.system(size: 20, weight: .medium))
            .foregroundStyle(color)
            .frame(width: 44, height: 44)
            .background(color.opacity(0.12))
            .clipShape(Circle())
    }
}

extension View {
    func cardStyle() -> some View {
        modifier(CardStyle())
    }

    func iconButton(color: Color = .brandAccent) -> some View {
        modifier(IconButtonStyle(color: color))
    }
}

// MARK: - Badge

struct BadgeStyle {
    let backgroundColor: Color
    let textColor: Color

    static let code = BadgeStyle(
        backgroundColor: Color(hex: "#4A90D9").opacity(0.12),
        textColor: Color(hex: "#4A90D9")
    )
    static let tempo = BadgeStyle(
        backgroundColor: Color(hex: "#2ECC71").opacity(0.12),
        textColor: Color(hex: "#2ECC71")
    )
    static let signature = BadgeStyle(
        backgroundColor: Color(hex: "#E8A838").opacity(0.12),
        textColor: Color(hex: "#E8A838")
    )
    static let gold = BadgeStyle(
        backgroundColor: Color.brandAccent.opacity(0.12),
        textColor: Color.brandAccent
    )
    static let primary = BadgeStyle(
        backgroundColor: Color.textPrimary.opacity(0.07),
        textColor: Color.textPrimary
    )
}

struct Badge: View {
    let text: String
    let style: BadgeStyle
    let icon: String?
    let isLarge: Bool

    init(_ text: String, style: BadgeStyle = .primary, icon: String? = nil, isLarge: Bool = false) {
        self.text = text
        self.style = style
        self.icon = icon
        self.isLarge = isLarge
    }

    var body: some View {
        HStack(spacing: isLarge ? 6 : 4) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(isLarge ? .callout : .caption2)
            }
            Text(text)
                .font(isLarge ? .bodyMedium : .labelMedium)
        }
        .foregroundStyle(style.textColor)
        .padding(.horizontal, isLarge ? Spacing.md : Spacing.sm)
        .padding(.vertical, isLarge ? 6 : 4)
        .background(style.backgroundColor)
        .clipShape(Capsule())
    }
}

// MARK: - Device Type

enum DeviceType {
    static var isIPad: Bool  { UIDevice.current.userInterfaceIdiom == .pad }
    static var isIPhone: Bool { UIDevice.current.userInterfaceIdiom == .phone }
}
