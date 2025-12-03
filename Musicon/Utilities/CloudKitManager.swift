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

    private init() {}

    // MARK: - Published Properties

    @Published var accountStatus: CKAccountStatus = .couldNotDetermine
    @Published var lastSyncDate: Date?
    @Published var showingAccountAlert = false

    // MARK: - Constants

    private let containerIdentifier = "iCloud.com.bear3745.Musicon.v2"

    // MARK: - Public Methods

    /// 앱 시작 시 iCloud 계정 상태 확인
    func checkAccountStatus() async {
        do {
            let container = CKContainer(identifier: containerIdentifier)
            let status = try await container.accountStatus()

            accountStatus = status

            print("📱 iCloud 계정 상태: \(statusDescription(status))")

            // 계정 사용 불가 시 알림 표시
            if status != .available {
                showingAccountAlert = true
            }

        } catch {
            print("❌ iCloud 계정 상태 확인 실패: \(error.localizedDescription)")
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
            return "알 수 없음"
        }
    }

    /// 계정 상태 아이콘
    func statusIcon(_ status: CKAccountStatus) -> String {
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

    /// 사용자 안내 메시지
    func userMessage(_ status: CKAccountStatus) -> String {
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
        print("🔄 동기화 시간 업데이트: \(Date())")
    }
}
