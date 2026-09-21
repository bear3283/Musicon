//
//  CloudKitManager.swift
//  Musicon
//
//  Created on 2025-11-02
//  iCloud account status monitoring and sync management
//

import CloudKit
import SwiftUI
import Combine

/// CloudKit 계정 상태 및 동기화 모니터링
@MainActor
final class CloudKitManager: ObservableObject {

    // MARK: - Singleton

    static let shared = CloudKitManager()

    private init() {
        // 이전 실행에서 CloudKit 초기화 실패한 경우 상태 복원
        if UserDefaults.standard.bool(forKey: "cloudKitContainerInitFailed") {
            isContainerUsingCloudKit = false
            containerInitErrorDescription = UserDefaults.standard.string(forKey: "cloudKitContainerInitError")
        }
    }

    // MARK: - Published Properties

    @Published var accountStatus: CKAccountStatus = .couldNotDetermine
    @Published var lastSyncDate: Date?
    @Published var showingAccountAlert = false

    /// SwiftData ModelContainer가 실제로 CloudKit을 사용하는지 여부.
    /// false이면 CloudKit 초기화 실패로 로컬 전용 모드로 동작 중.
    @Published var isContainerUsingCloudKit: Bool = true

    /// CloudKit 초기화 실패 시 에러 설명 (진단용)
    @Published var containerInitErrorDescription: String? = nil

    // MARK: - Constants

    private let containerIdentifier = "iCloud.com.bear3745.Musicon.v2"

    // MARK: - Public Methods

    /// 앱 시작 시 iCloud 계정 상태 확인
    func checkAccountStatus() async {
        do {
            let container = CKContainer(identifier: containerIdentifier)
            let status = try await container.accountStatus()

            accountStatus = status

            if status != .available {
                showingAccountAlert = true
            }

        } catch {
            accountStatus = .couldNotDetermine
        }
    }

    /// 계정 상태 설명 텍스트
    func statusDescription(_ status: CKAccountStatus) -> String {
        switch status {
        case .available:
            return "사용 가능"
        case .noAccount:
            return "iCloud 계정 없음"
        case .restricted:
            return "접근 제한됨"
        case .couldNotDetermine:
            return "확인 불가"
        case .temporarilyUnavailable:
            return "일시적으로 사용 불가"
        @unknown default:
            return LocalizedString.teamUnknown.localized
        }
    }

    /// 계정 상태 아이콘
    func statusIcon(_ status: CKAccountStatus) -> String {
        if status == .available && !isContainerUsingCloudKit {
            return "exclamationmark.triangle.fill"
        }
        switch status {
        case .available:
            return "checkmark.circle.fill"
        case .noAccount, .restricted, .temporarilyUnavailable:
            return "exclamationmark.triangle.fill"
        case .couldNotDetermine:
            return "questionmark.circle.fill"
        @unknown default:
            return "questionmark.circle.fill"
        }
    }

    /// 계정 상태 색상
    func statusColor(_ status: CKAccountStatus) -> Color {
        if status == .available && !isContainerUsingCloudKit {
            return .orange
        }
        switch status {
        case .available:
            return .green
        case .noAccount, .restricted, .temporarilyUnavailable:
            return .orange
        case .couldNotDetermine:
            return .gray
        @unknown default:
            return .gray
        }
    }

    /// 계정 상태 설명 텍스트 (동기화 상태 반영)
    var syncStatusDescription: String {
        if accountStatus == .available && !isContainerUsingCloudKit {
            return "동기화 오류"
        }
        return statusDescription(accountStatus)
    }

    /// 사용자 안내 메시지
    func userMessage(_ status: CKAccountStatus) -> String {
        // 계정은 정상이지만 컨테이너가 로컬 전용으로 초기화된 경우
        if status == .available && !isContainerUsingCloudKit {
            return "iCloud 계정은 확인됐지만 동기화를 시작하지 못했습니다. 앱을 재시작하거나 네트워크 연결을 확인해주세요."
        }
        switch status {
        case .available:
            return "iCloud 동기화가 활성화되어 있습니다. 데이터가 자동으로 iPad와 iPhone 간 동기화됩니다."
        case .noAccount:
            return "iCloud에 로그인되어 있지 않습니다. 설정 > Apple ID에서 로그인해주세요."
        case .restricted:
            return "iCloud 접근이 제한되어 있습니다. 설정 > 스크린 타임에서 확인해주세요."
        case .temporarilyUnavailable:
            return "iCloud 서비스를 일시적으로 사용할 수 없습니다. 네트워크 연결을 확인해주세요."
        case .couldNotDetermine:
            return "iCloud 상태를 확인할 수 없습니다. 나중에 다시 시도해주세요."
        @unknown default:
            return "iCloud 상태를 확인할 수 없습니다."
        }
    }

    /// 설정 앱 열기
    func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }

    /// 마지막 동기화 시간 업데이트 (수동)
    func updateLastSyncDate() {
        lastSyncDate = Date()
    }
}
