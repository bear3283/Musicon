//
//  DesignSystem.swift
//  Musicon
//
//  V2 Design System — Glass · 3D · Curves
//

import SwiftUI

// MARK: - Color Palette
//
// Adaptive Color System — iOS 26 표준에 맞춰 라이트/다크 모드 자동 대응.
//
// 사용 규칙:
//   - 텍스트:    textPrimary / textSecondary / textTertiary 만 사용
//   - 강조 컬러: brandAccent 는 배경/아이콘 전용 (텍스트 사용 시 대비 부족)
//   - 카드 배경: surfaceCard
//   - 화면 배경: brandSurface 또는 backgroundPrimary
//

extension Color {
    // MARK: Brand — Pantone 2026 팔레트 (Cloud Dancer · Hematite · Baltic Sea)
    //
    // Light: Cloud Dancer 배경 + Hematite 무채색 + Baltic Sea 액센트
    // Dark : Hematite 어두운 변형 배경 + Cloud Dancer 텍스트 + Baltic Sea 액센트
    //
    static let brandPrimary = Color(
        light: Color(hex: "#1A1A2E"),
        dark:  Color(hex: "#F0EEE9")  // Cloud Dancer
    )
    /// Baltic Sea (Pantone 14-4320 TCX) — 포인트 컬러
    static let brandAccent = Color(
        light: Color(hex: "#7AB6D9"),
        dark:  Color(hex: "#95C8E5")  // 다크 모드에선 살짝 밝게
    )
    /// 라이트: Cloud Dancer / 다크: Hematite 어두운 변형 (따뜻한 차콜)
    static let brandSurface = Color(
        light: Color(hex: "#F0EEE9"),
        dark:  Color(hex: "#1A1816")  // Hematite deep — 따뜻한 차콜
    )

    // MARK: Legacy aliases (기존 코드 호환)
    static let primaryBlack = Color.brandPrimary
    static let accentGold   = Color.brandAccent

    // MARK: Surface (Cloud Dancer / Hematite 톤)
    /// 카드 배경 — 라이트: 흰색, 다크: Hematite elevation 톤
    static let surfaceCard = Color(
        light: Color.white,
        dark:  Color(hex: "#25221F")  // Hematite 영감, 배경보다 밝아 elevation
    )
    /// 폼 필드 배경 — Hematite 톤
    static let surfaceSubtle = Color(
        light: Color(hex: "#E1DDD8"),
        dark:  Color(hex: "#221F1D")  // 배경보다 살짝 어두운 톤
    )
    /// Hematite 무채색 보더
    static let borderLight = Color(
        light: Color(hex: "#C8C2BC"),
        dark:  Color(hex: "#3A3531")  // Hematite 다크 보더
    )

    // MARK: Background (기존 호환)
    static let backgroundPrimary   = Color(UIColor.systemBackground)
    static let backgroundSecondary = Color(UIColor.secondarySystemBackground)
    static let surfaceColor        = Color(UIColor.tertiarySystemBackground)

    // MARK: Text
    /// 라이트: 깊은 네이비 / 다크: Cloud Dancer (대비 ↑)
    static let textPrimary = Color(
        light: Color(hex: "#1A1A2E"),
        dark:  Color(hex: "#F0EEE9")  // Cloud Dancer
    )
    /// Hematite (Pantone 17-5800 TCX) — 보조 텍스트, 다크에선 밝게
    static let textSecondary = Color(
        light: Color(hex: "#756F6B"),
        dark:  Color(hex: "#B5AFA8")  // Hematite light tone — 다크 모드 가독성
    )
    /// Hematite 더 흐린 변형 — placeholder, 비활성
    static let textTertiary = Color(
        light: Color(hex: "#A8A4A0"),
        dark:  Color(hex: "#85807A")  // Hematite mid-dark
    )

    // MARK: Badge
    static let codeBlue        = Color(hex: "#4A90D9")
    static let tempoGreen      = Color(hex: "#2ECC71")
    static let signatureOrange = Color(hex: "#E8A838")

    // MARK: Functional
    static let successGreen   = Color(hex: "#2ECC71")
    static let warningAmber   = Color(hex: "#F39C12")
    static let destructiveRed = Color(hex: "#E74C3C")

    // MARK: Initializers

    /// 라이트/다크 모드에 따라 자동 전환되는 컬러
    init(light: Color, dark: Color) {
        self.init(UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(dark)
                : UIColor(light)
        })
    }

    /// Hex 문자열로부터 Color 생성 ("#RRGGBB" 또는 "RRGGBB")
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

// MARK: - Gradients

extension LinearGradient {
    /// 화면 배경용 — 미세한 따뜻한 그래디언트
    static let brandSubtle = LinearGradient(
        colors: [.brandSurface, Color.brandSurface.opacity(0.85)],
        startPoint: .top, endPoint: .bottom
    )

    /// FAB / 강조 버튼용
    static let accentGlow = LinearGradient(
        colors: [.brandAccent, Color.brandAccent.opacity(0.85)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
}

// MARK: - Typography

extension Font {
    /// iPad 에서 폰트 사이즈를 키우는 스케일 (디바이스 자동 분기).
    /// iPhone = 1.0, iPad = 1.4 (약 +40%) — 시원한 가독성
    private static var scale: CGFloat { DeviceType.isIPad ? 1.4 : 1.0 }

    private static func sized(_ size: CGFloat, weight: Font.Weight, design: Font.Design = .default) -> Font {
        .system(size: size * scale, weight: weight, design: design)
    }

    // Hero — 화면 대표 타이틀
    static var heroTitle: Font    { sized(32, weight: .bold,     design: .rounded) }
    static var sectionTitle: Font { sized(20, weight: .bold,     design: .rounded) }

    // Card
    static var cardTitle: Font    { sized(17, weight: .semibold, design: .rounded) }
    static var cardSubtitle: Font { sized(14, weight: .regular,  design: .rounded) }
    static var cardCaption: Font  { sized(12, weight: .medium,   design: .rounded) }

    // Body
    static var bodyLarge: Font    { sized(17, weight: .regular) }
    static var bodyMedium: Font   { sized(15, weight: .regular) }
    static var bodySmall: Font    { sized(13, weight: .regular) }
    static var bodyRegular: Font  { sized(15, weight: .regular) }

    // Label
    static var labelLarge: Font   { sized(14, weight: .medium,   design: .rounded) }
    static var labelMedium: Font  { sized(12, weight: .medium,   design: .rounded) }
    static var labelSmall: Font   { sized(11, weight: .semibold, design: .rounded) }

    // Legacy aliases (그대로 스케일 적용)
    static var displayLarge: Font  { sized(34, weight: .bold) }
    static var displayMedium: Font { sized(28, weight: .bold) }
    static var displaySmall: Font  { sized(24, weight: .semibold) }
    static var titleLarge: Font    { sized(22, weight: .semibold, design: .rounded) }
    static var titleMedium: Font   { sized(18, weight: .semibold, design: .rounded) }
    static var titleSmall: Font    { sized(16, weight: .semibold, design: .rounded) }
}

// MARK: - Spacing

enum Spacing {
    /// iPad 에서 여백을 키워 더 시원한 레이아웃 (iPhone 1.0, iPad 1.2)
    private static var scale: CGFloat { DeviceType.isIPad ? 1.2 : 1.0 }

    static var xs:  CGFloat { 4  * scale }
    static var sm:  CGFloat { 8  * scale }
    static var md:  CGFloat { 16 * scale }
    static var lg:  CGFloat { 24 * scale }
    static var xl:  CGFloat { 32 * scale }
    static var xxl: CGFloat { 48 * scale }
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
//
// Liquid Glass 가드레일 (iOS 26 베스트 프랙티스)
//
// ✅ 사용해도 되는 곳:
//   - FloatingChordPreviewView (PiP 오버레이)
//   - 커스텀 탭바 / 네비게이션 바 배경
//   - 모달 시트의 헤더/그랩 핸들 영역
//   - 악보 위 오버레이 (섹션 핀, 코드 배지)
//   - FAB (musicGlassInteractive)
//
// ❌ 절대 쓰면 안 되는 곳:
//   - 리스트 셀 / 메인 카드 배경 (가독성 ↓, Apple Music iOS 26 백래시)
//   - 전체 화면 배경
//   - 스크롤되는 콘텐츠 위
//   - 모든 곳에 남용 (촌스러워짐 + GPU 비용)
//
// 다중 Glass 요소는 musicGlassGroup() 으로 묶어 컨테이너 비용 절감.
//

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

    /// 인터랙티브 Glass — 버튼/FAB용 (primary interactions 전용)
    @ViewBuilder
    func musicGlassInteractive(in shape: some Shape = Circle()) -> some View {
        if #available(iOS 26, *) {
            self.glassEffect(.regular.interactive(), in: shape)
        } else {
            self.background(.thinMaterial, in: shape)
        }
    }
}

/// 다중 Glass 요소 그룹화 — GPU 비용 절감 + 시각적 일관성
/// (iOS 26+ 에서만 컨테이너로 묶이고, fallback 은 단순 콘텐츠 래핑)
@ViewBuilder
func MusicGlassGroup<Content: View>(
    spacing: CGFloat = Spacing.sm,
    @ViewBuilder content: () -> Content
) -> some View {
    if #available(iOS 26, *) {
        GlassEffectContainer(spacing: spacing) {
            content()
        }
    } else {
        content()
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

// MARK: - V2 Form Fields
//
// 토스/당근식 입력 필드 — 부드러운 surfaceSubtle 배경 + hairline border.
// 모든 TextField / Picker 컨테이너에 .v2InputField() 적용 권장.
//

struct V2InputFieldStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(Spacing.md)
            .background(Color.surfaceSubtle)
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.medium)
                    .stroke(Color.borderLight, lineWidth: 0.5)
            )
    }
}

extension View {
    /// V2 입력 필드 외관 — TextField / 입력 박스 / Picker 컨테이너용
    func v2InputField() -> some View {
        modifier(V2InputFieldStyle())
    }
}

// MARK: - Motion Grammar
//
// 토스/당근식 통일된 모션 언어. 모든 애니메이션은 이 토큰에서 가져와야 함.
// 임의로 spring 파라미터를 새로 만들지 말 것.
//

enum MusiconMotion {
    /// 카드 프레스, 일반 탭 — 빠르고 응답적
    static let tap = Animation.spring(response: 0.25, dampingFraction: 0.7)

    /// 시트/모달 등장 — 부드럽고 안정적
    static let sheet = Animation.spring(response: 0.45, dampingFraction: 0.85)

    /// 콘텐츠 전환 (페이지, 탭 전환) — 자연스러운 흐름
    static let transition = Animation.spring(response: 0.35, dampingFraction: 0.8)

    /// 미세 상태 변화 (즐겨찾기 토글, 체크박스) — 톡톡 튀는
    static let snap = Animation.spring(response: 0.3, dampingFraction: 0.6)

    /// 정보 변화 (숫자 카운트, 텍스트 페이드) — 차분
    static let info = Animation.easeInOut(duration: 0.25)
}

// MARK: - Haptic Feedback
//
// 토스/당근 "센서블함" 의 핵심. .sensoryFeedback() modifier 와 함께 사용.
//
// 사용 예:
//   .sensoryFeedback(MusiconHaptic.selection, trigger: selectedID)
//   .sensoryFeedback(MusiconHaptic.success,   trigger: savedAt)
//

enum MusiconHaptic {
    /// 칩/카드 선택 — 가벼운 선택감
    static let selection: SensoryFeedback = .selection

    /// 곡 저장, 콘티 생성 완료 — 성공감
    static let success: SensoryFeedback = .success

    /// FAB 탭, 주요 액션 시작 — 묵직한 임팩트
    static let impact: SensoryFeedback = .impact(weight: .medium)

    /// 가벼운 탭 — 즐겨찾기 토글 등
    static let lightImpact: SensoryFeedback = .impact(weight: .light)

    /// 에러/경고
    static let warning: SensoryFeedback = .warning

    /// 토글 on/off
    static func toggle(_ isOn: Bool) -> SensoryFeedback {
        isOn ? .impact(weight: .light) : .selection
    }
}

// MARK: - Skeleton & Shimmer
//
// 로딩 상태용. 빈 카드를 깜빡이는 대신 콘텐츠 모양 그대로의 스켈레톤 표시.
//

struct ShimmerEffect: ViewModifier {
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    LinearGradient(
                        colors: [
                            .clear,
                            Color.white.opacity(0.5),
                            .clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(width: geo.size.width * 0.6)
                    .offset(x: phase * geo.size.width * 1.6)
                }
            )
            .mask(content)
            .onAppear {
                withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
    }
}

extension View {
    /// shimmer 효과 적용
    func shimmer() -> some View {
        modifier(ShimmerEffect())
    }
}

/// 곡 카드 스켈레톤
struct SongCardSkeleton: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.textTertiary.opacity(0.15))
                .frame(height: 18)
            HStack(spacing: Spacing.sm) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.textTertiary.opacity(0.15))
                    .frame(width: 50, height: 22)
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.textTertiary.opacity(0.15))
                    .frame(width: 70, height: 22)
            }
        }
        .padding(Spacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.surfaceCard)
        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
        .shimmer()
        .ambientShadow(intensity: 0.5)
    }
}

// MARK: - Music Identity Motifs

/// 5선 보표 패턴 — 빈 상태 / 헤더 배경 ghost 처리용
struct StaffLinesPattern: View {
    var lineCount: Int = 5
    var spacing: CGFloat = 6
    var opacity: Double = 0.06

    var body: some View {
        VStack(spacing: spacing) {
            ForEach(0..<lineCount, id: \.self) { _ in
                Rectangle()
                    .fill(Color.textTertiary.opacity(opacity))
                    .frame(height: 1)
            }
        }
    }
}
