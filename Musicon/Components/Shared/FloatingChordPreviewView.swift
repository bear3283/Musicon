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
                equalToConstant: min(UIScreen.main.bounds.width - 32, 360)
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

        // Pan 제스처 (헤더 영역에서만)
        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan))
        pan.delegate = self
        cardView.addGestureRecognizer(pan)
    }

    /// 헤더(상단 44pt) 안에서 시작한 드래그만 허용
    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        gestureRecognizer.location(in: cardView).y <= 44
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        let t = gesture.translation(in: view)
        switch gesture.state {
        case .changed:
            cardView.transform = CGAffineTransform(
                translationX: baseOffset.x + t.x,
                y: baseOffset.y + t.y
            )
        case .ended, .cancelled, .failed:
            baseOffset.x += t.x
            baseOffset.y += t.y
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
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.2), radius: 16, x: 0, y: 6)
        .onAppear {
            let norm = ChordAnalyzer.normalizedRoot(initialRoot)
            selectedRoot = norm
            if norm.contains("#") { accidentalMode = .sharp }
            progression = [ChordEntry(root: norm, quality: "")]
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack(spacing: 6) {
            Image(systemName: "line.3.horizontal")
                .font(.caption2)
                .foregroundStyle(Color.textSecondary)

            HStack(spacing: 3) {
                ForEach(AccidentalMode.allCases, id: \.self) { mode in
                    Button {
                        switchAccidental(to: mode)
                    } label: {
                        Text(mode.rawValue)
                            .font(.system(size: 14, weight: .bold))
                            .frame(width: 26, height: 24)
                            .foregroundStyle(accidentalMode == mode ? .white : Color.textSecondary)
                            .background(accidentalMode == mode ? Color.accentGold : Color(.systemGray5))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                withAnimation(.spring(response: 0.25)) {
                    showAdvanced.toggle()
                    if !showAdvanced && advancedQualities.map(\.value).contains(selectedQuality) {
                        selectedQuality = ""
                    }
                }
            } label: {
                Text("심화")
                    .font(.system(size: 12, weight: .bold))
                    .padding(.horizontal, 8).padding(.vertical, 4)
                    .foregroundStyle(showAdvanced ? .white : Color.textSecondary)
                    .background(showAdvanced ? Color.accentGold : Color(.systemGray5))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .buttonStyle(.plain)

            Spacer()

            Text(LocalizedString.chordPreviewTitle.localized)
                .font(.labelMedium)
                .foregroundStyle(Color.textPrimary)

            Spacer()

            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    isPresented = false
                }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Color.textSecondary)
            }
            .accessibilityLabel("닫기")
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.sm)
        .background(Color(.systemGray5))
        .frame(height: 44)
    }

    // MARK: - Picker Content

    private var pickerContent: some View {
        HStack(spacing: 0) {
            VStack(spacing: Spacing.xs) {
                Text(LocalizedString.chordPreviewRootLabel.localized)
                    .font(.caption2)
                    .foregroundStyle(Color.textSecondary)

                Picker(LocalizedString.chordPreviewRootLabel.localized, selection: $selectedRoot) {
                    ForEach(roots, id: \.self) { root in
                        Text(root).tag(root)
                    }
                }
                .pickerStyle(.wheel)
                .labelsHidden()
                .tint(.accentGold)
            }
            .frame(maxWidth: .infinity)

            VStack(spacing: Spacing.xs) {
                Text(LocalizedString.chordPreviewQualityLabel.localized)
                    .font(.caption2)
                    .foregroundStyle(Color.textSecondary)

                Picker(LocalizedString.chordPreviewQualityLabel.localized, selection: $selectedQuality) {
                    ForEach(allQualities, id: \.value) { q in
                        Text(q.display).tag(q.value)
                    }
                }
                .pickerStyle(.wheel)
                .labelsHidden()
                .tint(.accentGold)
            }
            .frame(maxWidth: .infinity)

            // 재생 + 진행 추가
            VStack(spacing: 6) {
                Text(" ").font(.caption2)

                Button {
                    player.play(root: selectedRoot, quality: selectedQuality)
                } label: {
                    ZStack {
                        Circle()
                            .fill(singlePlayActive ? Color(.systemGray3) : Color.accentGold)
                            .frame(width: 48, height: 48)
                        if singlePlayActive {
                            ProgressView().scaleEffect(0.8).tint(.white)
                        } else {
                            Image(systemName: "play.fill").font(.body).foregroundStyle(.white)
                        }
                    }
                }
                .disabled(player.isPlaying)
                .accessibilityLabel(LocalizedString.chordPreviewPlayButton.localized)

                Button {
                    withAnimation(.spring(response: 0.25)) {
                        progression.append(ChordEntry(root: selectedRoot, quality: selectedQuality))
                    }
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "plus").font(.system(size: 12, weight: .bold))
                        Text("진행").font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(progressionPlayActive ? Color.textSecondary : Color.accentGold)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        (progressionPlayActive ? Color.textSecondary : Color.accentGold).opacity(0.15)
                    )
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(progressionPlayActive)
            }
            .padding(.horizontal, 8)
        }
        .frame(height: DeviceType.isIPad ? 120 : 100)
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .background(Color(.systemGray6))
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
                VStack(spacing: 3) {
                    Image(systemName: progressionPlayActive ? "stop.fill" : "play.fill")
                        .font(.system(size: 16))
                    Text(progressionPlayActive ? "정지" : "전체")
                        .font(.system(size: 11, weight: .semibold))
                }
                .foregroundStyle(Color.accentGold)
                .frame(width: 52, height: 48)
            }
            .buttonStyle(.plain)
            .disabled(singlePlayActive)

            Button {
                withAnimation(.spring(response: 0.25)) {
                    player.stop()
                    progression = []
                }
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.textSecondary)
                    .frame(width: 44, height: 48)
            }
            .buttonStyle(.plain)
        }
        .background(Color(.systemGray5))
    }

    private func progressionChip(entry: ChordEntry, index: Int) -> some View {
        let isActive = player.progressionIndex == index
        return HStack(spacing: 3) {
            Text(entry.displayName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(isActive ? .white : Color.textPrimary)

            Button {
                withAnimation(.spring(response: 0.2)) {
                    progression.removeAll { $0.id == entry.id }
                    if progression.isEmpty { player.stop() }
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(isActive ? .white.opacity(0.8) : Color.textSecondary)
            }
            .buttonStyle(.plain)
            .disabled(progressionPlayActive)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(isActive ? Color.accentGold : Color(.systemGray4))
        .clipShape(Capsule())
        .onTapGesture {
            player.play(root: entry.root, quality: entry.quality)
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
