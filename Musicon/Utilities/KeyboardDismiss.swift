//
//  KeyboardDismiss.swift
//  Musicon
//
//  앱 전역: 텍스트 필드 밖(다른 필드·버튼 포함) 아무 곳이나 탭하면 키보드를 내린다.
//  윈도우에 탭 제스처를 1회 부착하며, cancelsTouchesInView = false 라서
//  버튼·다른 필드 탭 등 기존 동작은 그대로 유지된다.
//

import UIKit

final class KeyboardDismissGestureDelegate: NSObject, UIGestureRecognizerDelegate {
    static let shared = KeyboardDismissGestureDelegate()

    /// 현재 first responder 의 편집 종료 → 키보드 내림
    @objc func dismissKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil
        )
    }

    // 다른 제스처(스크롤·버튼 등)와 동시에 인식 → 기존 인터랙션 방해 안 함
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
    ) -> Bool {
        true
    }

    /// 텍스트 입력 위젯(UITextField·UITextView) 또는 그 자손을 탭하면 이 제스처를 발동하지 않는다.
    /// → 포커스된 필드를 다시 탭했을 때 paste 메뉴/커서 이동 등 시스템 기본 동작이 정상 노출되도록.
    /// (SwiftUI 의 TextField·TextEditor 도 내부적으로 UITextField·UITextView 를 사용하므로 동일하게 보호된다)
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldReceive touch: UITouch
    ) -> Bool {
        var view = touch.view
        while let v = view {
            if v is UITextField || v is UITextView { return false }
            view = v.superview
        }
        return true
    }
}

extension UIApplication {
    /// 키 윈도우에 키보드 내림용 탭 제스처를 (중복 없이) 부착한다.
    func enableKeyboardDismissOnTap() {
        guard let window = connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows })
            .first(where: { $0.isKeyWindow }) else { return }

        // 중복 부착 방지
        if window.gestureRecognizers?.contains(where: { $0.name == "keyboardDismissTap" }) == true {
            return
        }

        let tap = UITapGestureRecognizer(
            target: KeyboardDismissGestureDelegate.shared,
            action: #selector(KeyboardDismissGestureDelegate.dismissKeyboard)
        )
        tap.name = "keyboardDismissTap"
        tap.requiresExclusiveTouchType = false
        tap.cancelsTouchesInView = false      // 다른 컨트롤 탭 그대로 동작
        tap.delegate = KeyboardDismissGestureDelegate.shared
        window.addGestureRecognizer(tap)
    }
}
