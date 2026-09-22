//
//  FloatingChordPreviewView.swift
//  Musicon
//
//  PiP 스타일 드래그 가능 코드 미리듣기 + 코드 진행 빌더
//
//  ── 드래그 구현 ────────────────────────────────────────────────────────────────
//  UIKit UIPanGestureRecognizer로 드래그 처리.
//  SwiftUI DragGesture 미사용 → 렌더 사이클 완전 우회 → 떨림 없음.
//  헤더 영역(상단 44pt)에서만 드래그 인식. 피커 터치에 간섭 없음.
//

import SwiftUI

// MARK: - Chord Entry

private struct ChordEntry: Identifiable {
    let id = UUID()
    let root: String
    let quality: String

    var chordName: String { root + quality }
    var displayName: String { quality.isEmpty ? root : root + quality }
}

// MARK: - UIKit: Pass-Through Container

/// 카드 영역 밖 터치는 아래 뷰로 통과시킴
private final class PIPContainerView: UIView {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let result = super.hitTest(point, with: event)
        return result === self ? nil : result
    }
}

// MARK: - UIKit: PIP View Controller

final class FloatingPIPViewController: UIViewController, UIGestureRecognizerDelegate {

    private let cardView = UIView()
    private var hostingVC: UIHostingController<FloatingChordContent>!
    private var baseOffset: CGPoint = .zero
    private let dragHaptic = UIImpactFeedbackGenerator(style: .light)

    init(isPresented: Binding<Bool>, initialRoot: String) {
        super.init(nibName: nil, bundle: nil)
        hostingVC = UIHostingController(
            rootView: FloatingChordContent(isPresented: isPresented, initialRoot: initialRoot)
        )
    }

    override func loadView() {
        view = PIPContainerView()
        view.backgroundColor = .clear
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        // 카드 뷰 (중앙 고정, 너비만 제약)
        cardView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(cardView)
        NSLayoutConstraint.activate([
            cardView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            cardView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            cardView.widthAnchor.constraint(
                equalToConstant: DeviceType.isIPad
                    ? min(UIScreen.main.bounds.width - 64, 608) // iPhone 360 × 1.69
                    : min(UIScreen.main.bounds.width - 32, 360)
            ),
        ])

        // SwiftUI 콘텐츠 삽입
        addChild(hostingVC)
        hostingVC.view.backgroundColor = .clear
        hostingVC.view.translatesAutoresizingMaskIntoConstraints = false
        cardView.addSubview(hostingVC.view)
        NSLayoutConstraint.activate([
            hostingVC.view.topAnchor.constraint(equalTo: cardView.topAnchor),
            hostingVC.view.leadingAnchor.constraint(equalTo: cardView.leadingAnchor),
            hostingVC.view.trailingAnchor.constraint(equalTo: cardView.trailingAnchor),
            hostingVC.view.bottomAnchor.constraint(equalTo: cardView.bottomAnchor),
        ])
        hostingVC.didMove(toParent: self)

        // Pan 제스처 — UI 구조 변경으로 헤더 거의 비어있어 cancelsTouchesInView 기본값(true) 으로 충분
        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan))
        pan.delegate = self
        cardView.addGestureRecognizer(pan)

        dragHaptic.prepare()
    }

    /// 드래그 가능 영역: 카드 전체. 단 picker wheel 영역 만 제외.
    /// → wheel 스크롤과 충돌 방지. 헤더 / progression / 빈 공간 모두 드래그 가능.
    /// 헤더의 SwiftUI 버튼은 자체 hit test 가 우선 → 버튼 탭 정상.
    /// 헤더 빈 영역 (grab handle, 가운데 텍스트 주변) 에서 드래그 시작.
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        let y = gestureRecognizer.location(in: cardView).y
        // iPad scale (PiP 내부 s=1.69) 반영
        // 헤더: iPhone 56pt × s, picker: iPhone 110pt × s
        let headerHeight: CGFloat = DeviceType.isIPad ? 95 : 56  // 56 × 1.69
        let pickerHeight: CGFloat = DeviceType.isIPad ? 186 : 110 // 110 × 1.69
        let pickerBottom = headerHeight + pickerHeight + 16
        return y < headerHeight || y > pickerBottom
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        let t = gesture.translation(in: view)
        let v = gesture.velocity(in: view)

        switch gesture.state {
        case .began:
            dragHaptic.impactOccurred(intensity: 0.6)

        case .changed:
            // 3D tilt: 속도 기반으로 -8°~8° 기울임 + 평면 이동
            let tiltY = max(-8, min(8, v.x / 200))  // 좌우 속도 → y축 회전
            let tiltX = max(-8, min(8, -v.y / 200)) // 상하 속도 → x축 회전

            var transform = CATransform3DIdentity
            transform.m34 = -1.0 / 800  // perspective
            transform = CATransform3DTranslate(
                transform,
                baseOffset.x + t.x,
                baseOffset.y + t.y,
                0
            )
            transform = CATransform3DRotate(transform, tiltY * .pi / 180, 0, 1, 0)
            transform = CATransform3DRotate(transform, tiltX * .pi / 180, 1, 0, 0)
            cardView.layer.transform = transform

        case .ended, .cancelled, .failed:
            baseOffset.x += t.x
            baseOffset.y += t.y
            dragHaptic.impactOccurred(intensity: 0.4)

            // 회전 0으로 spring back, 위치는 유지
            UIView.animate(
                withDuration: 0.4,
                delay: 0,
                usingSpringWithDamping: 0.7,
                initialSpringVelocity: 0.5,
                options: [.allowUserInteraction]
            ) { [weak self] in
                guard let self else { return }
                var transform = CATransform3DIdentity
                transform.m34 = -1.0 / 800
                transform = CATransform3DTranslate(
                    transform,
                    self.baseOffset.x,
                    self.baseOffset.y,
                    0
                )
                self.cardView.layer.transform = transform
            }

        default:
            break
        }
    }

    required init?(coder: NSCoder) { fatalError() }
}

// MARK: - SwiftUI Wrapper

struct FloatingChordPreviewView: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    var initialRoot: String = "C"

    func makeUIViewController(context: Context) -> FloatingPIPViewController {
        FloatingPIPViewController(isPresented: $isPresented, initialRoot: initialRoot)
    }

    func updateUIViewController(_ vc: FloatingPIPViewController, context: Context) {}
}

// MARK: - SwiftUI Content

private struct FloatingChordContent: View {
    @Binding var isPresented: Bool
    var initialRoot: String

    @State private var selectedRoot = "C"
    @State private var selectedQuality = ""
    @State private var accidentalMode: AccidentalMode = .flat
    @State private var showAdvanced = false
    @State private var player = ChordSoundPlayer.shared
    @State private var progression: [ChordEntry] = []

    /// iPad 에서 PiP 내부 요소 전체 확대 (iPhone 대비 ~+69%, iPad 이전 대비 +30%)
    private var s: CGFloat { DeviceType.isIPad ? 1.69 : 1.0 }
    /// 글자 전용 배율 — 레이아웃(s)보다 작게 하여 iPad 글자만 축소
    private var fs: CGFloat { DeviceType.isIPad ? 1.45 : 1.0 }

    private var roots: [String] { accidentalMode.roots }

    private let basicQualities: [(display: String, value: String)] = [
        ("Major", ""), ("m", "m"), ("7", "7"), ("maj7", "maj7"),
        ("m7", "m7"), ("dim", "dim"), ("aug", "aug"),
        ("sus2", "sus2"), ("sus4", "sus4"), ("m7♭5", "m7b5"),
        ("dim7", "dim7"), ("mM7", "mM7"),
    ]
    private let advancedQualities: [(display: String, value: String)] = [
        ("add9", "add9"), ("6", "6"), ("m6", "m6"),
        ("9", "9"), ("maj9", "maj9"), ("m9", "m9"),
        ("7sus4", "7sus4"), ("7♭9", "7b9"), ("7♯9", "7#9"), ("13", "13"),
    ]
    private var allQualities: [(display: String, value: String)] {
        showAdvanced ? basicQualities + advancedQualities : basicQualities
    }

    private var singlePlayActive: Bool {
        player.isPlaying && player.progressionIndex == nil
    }
    private var progressionPlayActive: Bool {
        player.isPlaying && player.progressionIndex != nil
    }

    var body: some View {
        VStack(spacing: 0) {
            headerView
            pickerContent
            if !progression.isEmpty {
                progressionSection
            }
        }
        .musicGlass(radius: CornerRadius.large)
        .ambientShadow(color: .brandPrimary, intensity: 1.4)
        .sensoryFeedback(MusiconHaptic.impact, trigger: player.isPlaying)
        .sensoryFeedback(MusiconHaptic.success, trigger: progression.count)
        // 코드 wheel 을 돌려 멈추면 자동 재생 (진행 재생 중에는 억제)
        .chordPickerAutoSound(root: selectedRoot, quality: selectedQuality, suppress: progressionPlayActive)
        .onAppear {
            let norm = ChordAnalyzer.normalizedRoot(initialRoot)
            selectedRoot = norm
            if norm.contains("#") { accidentalMode = .sharp }
            progression = [ChordEntry(root: norm, quality: "")]
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack(spacing: 6 * s) {
            // Grab handle — 좌측
            Capsule()
                .fill(Color.textTertiary.opacity(0.55))
                .frame(width: 36 * s, height: 5 * s)

            Spacer()

            Text(LocalizedString.chordPreviewTitle.localized)
                .font(.system(size: 13 * fs, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.textPrimary)

            Spacer()

            Button {
                withAnimation(MusiconMotion.sheet) {
                    isPresented = false
                }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 20 * fs))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 44 * s, height: 44 * s) // 표준 hit area (HIG)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(LocalizedString.chordPreviewClose.localized)
            .sensoryFeedback(MusiconHaptic.lightImpact, trigger: isPresented)
        }
        .padding(.horizontal, Spacing.md)
        .frame(height: 56 * s) // 외부 padding 제거 → frame 자체로 헤더 영역 명확
    }

    // MARK: - Modifier Column (♭ / ♯ / 심화)

    private var modifierColumn: some View {
        VStack(spacing: 6 * s) {
            ForEach(AccidentalMode.allCases, id: \.self) { mode in
                Button {
                    switchAccidental(to: mode)
                } label: {
                    Text(mode.rawValue)
                        .font(.system(size: 14 * fs, weight: .bold, design: .rounded))
                        .frame(width: 34 * s, height: 26 * s)
                        .foregroundStyle(accidentalMode == mode ? .white : Color.textSecondary)
                        .background(accidentalMode == mode ? Color.brandAccent : Color.surfaceSubtle)
                        .clipShape(RoundedRectangle(cornerRadius: 6 * s))
                }
                .buttonStyle(.plain)
                .sensoryFeedback(MusiconHaptic.selection, trigger: accidentalMode)
            }

            Button {
                withAnimation(MusiconMotion.snap) {
                    showAdvanced.toggle()
                    if !showAdvanced && advancedQualities.map(\.value).contains(selectedQuality) {
                        selectedQuality = ""
                    }
                }
            } label: {
                Text(LocalizedString.chordPreviewAdvanced.localized)
                    .font(.system(size: 12 * fs, weight: .bold, design: .rounded))
                    .frame(width: 34 * s, height: 26 * s)
                    .foregroundStyle(showAdvanced ? .white : Color.textSecondary)
                    .background(showAdvanced ? Color.brandAccent : Color.surfaceSubtle)
                    .clipShape(RoundedRectangle(cornerRadius: 6 * s))
            }
            .buttonStyle(.plain)
            .sensoryFeedback(MusiconHaptic.selection, trigger: showAdvanced)
        }
    }

    // MARK: - Picker Content

    private var pickerContent: some View {
        HStack(spacing: 6 * s) {
            // 좌측 — ♭ / ♯ / 심화 (세로 3행)
            modifierColumn

            // 코드 picker
            Picker(LocalizedString.chordPreviewRootLabel.localized, selection: $selectedRoot) {
                ForEach(roots, id: \.self) { root in
                    Text(root).font(.system(size: 17 * fs)).tag(root)
                }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
            .tint(.brandAccent)
            .frame(maxWidth: .infinity)

            // 품질 picker
            Picker(LocalizedString.chordPreviewQualityLabel.localized, selection: $selectedQuality) {
                ForEach(allQualities, id: \.value) { q in
                    Text(q.display).font(.system(size: 17 * fs)).tag(q.value)
                }
            }
            .pickerStyle(.wheel)
            .labelsHidden()
            .tint(.brandAccent)
            .frame(maxWidth: .infinity)

            // 우측 — 재생 + 진행 추가 (세로)
            VStack(spacing: 6 * s) {
                Button {
                    player.play(root: selectedRoot, quality: selectedQuality)
                } label: {
                    ZStack {
                        Circle()
                            .fill(
                                singlePlayActive
                                    ? AnyShapeStyle(Color.textTertiary.opacity(0.5))
                                    : AnyShapeStyle(LinearGradient.accentGlow)
                            )
                            .frame(width: 40 * s, height: 40 * s)
                            .ambientShadow(color: .brandAccent, intensity: singlePlayActive ? 0 : 1.2)
                        if singlePlayActive {
                            ProgressView().scaleEffect(0.7 * s).tint(.white)
                        } else {
                            Image(systemName: "play.fill")
                                .font(.system(size: 15 * fs, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                    }
                }
                .disabled(player.isPlaying)
                .accessibilityLabel(LocalizedString.chordPreviewPlayButton.localized)

                Button {
                    withAnimation(MusiconMotion.snap) {
                        progression.append(ChordEntry(root: selectedRoot, quality: selectedQuality))
                    }
                } label: {
                    HStack(spacing: 4 * s) {
                        Image(systemName: "plus").font(.system(size: 13 * fs, weight: .bold))
                        Text(LocalizedString.chordPreviewProgression.localized).font(.system(size: 13 * fs, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(progressionPlayActive ? Color.textSecondary : Color.brandAccent)
                    .padding(.horizontal, 10 * s)
                    .padding(.vertical, 7 * s)
                    .background(
                        (progressionPlayActive ? Color.textSecondary : Color.brandAccent).opacity(0.18)
                    )
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(progressionPlayActive)
            }
        }
        .frame(height: DeviceType.isIPad ? 130 : 110)
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
    }

    // MARK: - Progression Section

    private var progressionSection: some View {
        HStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(progression.enumerated()), id: \.element.id) { index, entry in
                        progressionChip(entry: entry, index: index)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }

            Divider().frame(height: 28).padding(.vertical, 8)

            Button {
                if progressionPlayActive {
                    player.stop()
                } else {
                    player.playProgression(progression.map(\.chordName))
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(
                            singlePlayActive
                                ? AnyShapeStyle(Color.textTertiary.opacity(0.5))
                                : AnyShapeStyle(LinearGradient.accentGlow)
                        )
                        .frame(width: 45 * s, height: 45 * s)
                        .ambientShadow(color: .brandAccent, intensity: singlePlayActive ? 0 : 1.2)
                    VStack(spacing: 1 * s) {
                        Image(systemName: progressionPlayActive ? "stop.fill" : "play.fill")
                            .font(.system(size: 14 * fs, weight: .semibold))
                        Text(progressionPlayActive ? LocalizedString.chordPreviewStop.localized : LocalizedString.tagFilterAll.localized)
                            .font(.system(size: 9 * fs, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(.white)
                }
            }
            .buttonStyle(.plain)
            .disabled(singlePlayActive)
            .padding(.trailing, 24)
        }
        .background(Color.surfaceSubtle.opacity(0.5))
    }

    private func progressionChip(entry: ChordEntry, index: Int) -> some View {
        let isActive = player.progressionIndex == index
        return HStack(spacing: 5 * s) {
            Text(entry.displayName)
                .font(.system(size: 16 * fs, weight: .bold, design: .rounded))
                .foregroundStyle(isActive ? .white : Color.textPrimary)

            // X 시각 표시 — 칩 자체 탭으로 삭제됨을 명확히
            Image(systemName: "xmark")
                .font(.system(size: 10 * fs, weight: .bold))
                .foregroundStyle(isActive ? .white.opacity(0.7) : Color.textSecondary)
                .opacity(progressionPlayActive ? 0.3 : 1)
        }
        .padding(.horizontal, 12 * s)
        .padding(.vertical, 8 * s)
        .background(isActive ? Color.brandAccent : Color.surfaceSubtle)
        .clipShape(Capsule())
        .scaleEffect(isActive ? 1.05 : 1.0)
        .animation(MusiconMotion.snap, value: isActive)
        .onTapGesture {
            // 진행 재생 중이 아닐 때만 — 칩 탭 = 삭제
            guard !progressionPlayActive else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(MusiconMotion.snap) {
                progression.removeAll { $0.id == entry.id }
                if progression.isEmpty { player.stop() }
            }
        }
    }

    private func switchAccidental(to mode: AccidentalMode) {
        guard mode != accidentalMode else { return }
        let mapped = mode.enharmonicMap[selectedRoot] ?? selectedRoot
        accidentalMode = mode
        selectedRoot = mapped
    }
}

#Preview {
    ZStack {
        Color(.systemGroupedBackground).ignoresSafeArea()
        FloatingChordPreviewView(isPresented: .constant(true), initialRoot: "Am")
            .transition(.scale(scale: 0.85).combined(with: .opacity))
    }
}
