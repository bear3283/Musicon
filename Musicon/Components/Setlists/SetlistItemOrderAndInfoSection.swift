//
//  SetlistItemOrderAndInfoSection.swift
//  Musicon
//
//  Extracted from SetlistItemDetailView.swift
//  Order + song info (key, tempo, time signature, youtube) section
//

import SwiftUI
import SwiftData

struct SetlistItemOrderAndInfoSection: View {
    @Environment(\.modelContext) private var modelContext
    let order: Int
    let total: Int
    let item: SetlistItem

    @State private var editedKey: String = "C"
    @State private var editedTempo: Int = 120
    @State private var editedTimeSignature: String = "4/4"
    @State private var editedYoutubeLink: String = ""
    @State private var isEditingLink: Bool = false
    @FocusState private var isLinkFocused: Bool

    let keys = [
        "C", "C#", "Db", "D", "D#", "Eb", "E", "Fb", "F", "F#", "Gb", "G", "G#", "Ab", "A", "A#", "Bb", "B", "Cb"
    ]
    let tempoOptions = Array(stride(from: 40, through: 200, by: 1))
    let timeSignatures = ["4/4", "3/4", "6/8", "2/4", "5/4", "7/8", "12/8"]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.lg) {
            // 순서 정보 + 곡 정보 제목 (한 줄)
            HStack(alignment: .center) {
                // 순서
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(LocalizedString.setlistItemOrder.localized)
                        .font(.labelMedium)
                        .foregroundStyle(Color.textSecondary)
                    Text("\(order) / \(total)")
                        .font(.titleLarge)
                        .fontWeight(.bold)
                        .foregroundStyle(Color.accentGold)
                }

                Spacer()

                // 곡 정보 레이블
                Text(LocalizedString.songInfo.localized)
                    .font(.titleMedium)
            }

            // 가로 배치된 피커
            HStack(spacing: DeviceType.isIPad ? 8 : 4) {
                VStack(spacing: Spacing.xs) {
                    Text(LocalizedString.musicKey.localized)
                        .font(DeviceType.isIPad ? .bodyMedium : .caption2)
                        .foregroundStyle(Color.textSecondary)

                    Picker(LocalizedString.musicKey.localized, selection: $editedKey) {
                        ForEach(keys, id: \.self) { keyOption in
                            Text(keyOption).tag(keyOption)
                        }
                    }
                    .pickerStyle(.wheel)
                    .labelsHidden()
                    .tint(.accentGold)
                    .onChange(of: editedKey) { _, _ in
                        saveChanges()
                    }
                    // 조성 wheel 을 돌려 멈추면 해당 코드 자동 재생
                    .chordPickerAutoSound(root: editedKey, quality: "")
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: Spacing.xs) {
                    Text(LocalizedString.musicTempo.localized)
                        .font(DeviceType.isIPad ? .bodyMedium : .caption2)
                        .foregroundStyle(Color.textSecondary)

                    Picker(LocalizedString.musicTempo.localized, selection: $editedTempo) {
                        ForEach(tempoOptions, id: \.self) { bpm in
                            Text("\(bpm)").tag(bpm)
                        }
                    }
                    .pickerStyle(.wheel)
                    .labelsHidden()
                    .tint(.accentGold)
                    .onChange(of: editedTempo) { _, _ in
                        saveChanges()
                    }
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: Spacing.xs) {
                    Text(LocalizedString.musicTimeSignature.localized)
                        .font(DeviceType.isIPad ? .bodyMedium : .caption2)
                        .foregroundStyle(Color.textSecondary)

                    Picker(LocalizedString.musicTimeSignature.localized, selection: $editedTimeSignature) {
                        ForEach(timeSignatures, id: \.self) { signature in
                            Text(signature).tag(signature)
                        }
                    }
                    .pickerStyle(.wheel)
                    .labelsHidden()
                    .tint(.accentGold)
                    .onChange(of: editedTimeSignature) { _, _ in
                        saveChanges()
                    }
                }
                .frame(maxWidth: .infinity)

                TapTempoControl(bpm: $editedTempo)
                    .padding(.leading, 8)
                    .offset(y: DeviceType.isIPad ? 24 : 20)   // 탭 시 뜨는 BPM 버블 공간 확보 (행 높이의 ~20% 하단)
            }
            .frame(height: DeviceType.isIPad ? 120 : 100)
            .padding(.horizontal, DeviceType.isIPad ? 12 : 6)
            .padding(.vertical, DeviceType.isIPad ? 12 : 8)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))

            ChordSoundHintView()

            // 유튜브 링크 입력
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text(LocalizedString.songYoutubeLink.localized)
                    .font(.labelMedium)
                    .foregroundStyle(Color.textSecondary)

                if !editedYoutubeLink.isEmpty && !isEditingLink {
                    // 캡슐 UI: 링크가 등록된 상태
                    HStack(spacing: Spacing.sm) {
                        Image(systemName: "play.rectangle.fill")
                            .font(.bodyMedium)
                            .foregroundStyle(.red)

                        Text("YouTube")
                            .font(.bodyMedium)
                            .foregroundStyle(Color.textPrimary)
                            .lineLimit(1)

                        Spacer()

                        Button {
                            editedYoutubeLink = ""
                            saveChanges()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(Color.textTertiary)
                        }
                        .accessibilityLabel(LocalizedString.setlistItemRemoveLink.localized)
                    }
                    .padding(Spacing.md)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                    .contentShape(Rectangle())
                    .onTapGesture {
                        isEditingLink = true
                        isLinkFocused = true
                    }
                } else {
                    // TextField: 링크 입력 상태
                    TextField(LocalizedString.songYoutubePlaceholder.localized, text: $editedYoutubeLink)
                        .font(.bodyMedium)
                        .textFieldStyle(.plain)
                        .padding(Spacing.md)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: CornerRadius.medium))
                        .tint(.accentGold)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .focused($isLinkFocused)
                        .onChange(of: editedYoutubeLink) { _, _ in
                            saveChanges()
                        }
                        .onSubmit {
                            isLinkFocused = false
                            isEditingLink = false
                        }
                        .accessibilityLabel(LocalizedString.songYoutubeLink.localized)
                        .accessibilityHint(LocalizedString.songYoutubeViewHint.localized)
                }
            }
        }
        .onAppear {
            loadCurrentValues()
        }
    }

    private func loadCurrentValues() {
        editedKey = item.key ?? "C"
        editedTempo = item.tempo ?? 120
        editedTimeSignature = item.timeSignature ?? "4/4"
        editedYoutubeLink = item.youtubeLink ?? ""
        isEditingLink = false
    }

    private func saveChanges() {
        item.key = editedKey
        item.tempo = editedTempo
        item.timeSignature = editedTimeSignature

        let trimmedLink = editedYoutubeLink.trimmingCharacters(in: .whitespacesAndNewlines)
        item.youtubeLink = trimmedLink.isEmpty ? nil : trimmedLink

        item.setlist?.updatedAt = Date()
        try? modelContext.save()
    }
}
