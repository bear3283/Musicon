// marketing_shot.swift
//
// App Store 마케팅 이미지 합성기 (iPhone, 1242×2688 PNG).
// 밝은 그라데이션 배경 + 심플 라운드 폰 프레임 + 앱 스크린샷 +
// 강조 요소(예: 곡 구조 칩)를 잘라 확대해 폰 밖으로 "튀어나오게" + 상단 캡션.
//
// 실행:
//   swift scripts/marketing_shot.swift                 # 입력 없으면 더미 화면으로 파이프라인 검증
//   swift scripts/marketing_shot.swift <screenshot.png> <out.png>
//
// 강조 영역(crop)·캡션은 아래 Config 에서 조정.

import Foundation
import CoreGraphics
import ImageIO
import CoreText

// MARK: - Config

enum Config {
    /// IPAD 환경변수가 있으면 iPad 가로(2752×2064), 없으면 iPhone 세로(1242×2688)
    static let isIPad = ProcessInfo.processInfo.environment["IPAD"] != nil
    static let canvas: CGSize = isIPad ? CGSize(width: 2752, height: 2064) : CGSize(width: 1242, height: 2688)

    // 캡션
    static let title = "한눈에 들어오는 곡 구조"
    static let subtitle: String? = "반복 구간도 ×2 로 깔끔하게"

    // 강조(튀어나올) 영역 — 스크린샷 기준 정규화 좌표(0~1, 좌상단 원점)
    // 곡 구조 플로우 칩 영역 (IMG_8374, 1206×2622 기준) — 팔레트 행 제외, 플로우 4줄만
    static let cropNorm = CGRect(x: 0.035, y: 0.358, width: 0.93, height: 0.215)

    // 배경 그라데이션 (밝은 웜톤)
    static let bgTop = hex("#FCF9F2")
    static let bgBottom = hex("#EBE1CE")

    // 폰 프레임
    static let bezel: CGFloat = 18
    static let frameCorner: CGFloat = 96
    static let bezelColor = hex("#1C1C1E")
    static let screenAspect: CGFloat = 9.0 / 19.5   // w/h
}

// MARK: - Helpers

func hex(_ s: String) -> CGColor {
    var h = s
    if h.hasPrefix("#") { h.removeFirst() }
    let v = UInt32(h, radix: 16) ?? 0
    let r = CGFloat((v >> 16) & 0xFF) / 255
    let g = CGFloat((v >> 8) & 0xFF) / 255
    let b = CGFloat(v & 0xFF) / 255
    return CGColor(srgbRed: r, green: g, blue: b, alpha: 1)
}

func loadImage(_ path: String) -> CGImage? {
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil) else { return nil }
    return CGImageSourceCreateImageAtIndex(src, 0, nil)
}

func savePNG(_ image: CGImage, to path: String) {
    let url = URL(fileURLWithPath: path) as CFURL
    guard let dest = CGImageDestinationCreateWithURL(url, "public.png" as CFString, 1, nil) else {
        fputs("❌ destination 생성 실패\n", stderr); exit(1)
    }
    CGImageDestinationAddImage(dest, image, nil)
    if !CGImageDestinationFinalize(dest) { fputs("❌ PNG 저장 실패\n", stderr); exit(1) }
}

// 좌상단 기준 사각형 → CoreGraphics 기본(좌하단) 좌표 변환
func topRect(_ x: CGFloat, _ top: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
    CGRect(x: x, y: Config.canvas.height - top - h, width: w, height: h)
}

let ctx: CGContext = {
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    return CGContext(data: nil,
                     width: Int(Config.canvas.width), height: Int(Config.canvas.height),
                     bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                     bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}()

func roundedPath(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

/// 좌상단 기준 top y 에 텍스트. align=.center 면 anchorX 중심, .left 면 anchorX 가 좌측 끝. 반환: 텍스트 높이
@discardableResult
func drawText(_ s: String, fontName: String, size: CGFloat, color: CGColor,
              centerX anchorX: CGFloat, top: CGFloat, leftAligned: Bool = false) -> CGFloat {
    let font = CTFontCreateWithName(fontName as CFString, size, nil)
    let attrs: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): color
    ]
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
    let bounds = CTLineGetBoundsWithOptions(line, .useOpticalBounds)
    let ascent = CTFontGetAscent(font)
    let descent = CTFontGetDescent(font)
    let x = leftAligned ? anchorX : anchorX - bounds.width / 2
    let baselineFromTop = top + ascent
    ctx.textMatrix = .identity
    ctx.textPosition = CGPoint(x: x, y: Config.canvas.height - baselineFromTop)
    CTLineDraw(line, ctx)
    return ascent + descent
}

/// 입력이 없을 때 파이프라인 검증용 더미 앱 화면 생성
func makeDummyScreenshot() -> CGImage {
    let w = 1206, h = 2622
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                      space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(hex("#F4F1EA")); c.fill(CGRect(x: 0, y: 0, width: w, height: h))
    // 상단 제목 영역
    c.setFillColor(hex("#FFFFFF"))
    c.addPath(CGPath(roundedRect: CGRect(x: 60, y: h - 360, width: w - 120, height: 240), cornerWidth: 28, cornerHeight: 28, transform: nil))
    c.fillPath()
    // 구조 칩 줄 (cropNorm 0.30~0.43 위치쯤): 색색의 라운드 칩
    let chipColors = ["#3B82F6", "#D9A521", "#3B82F6", "#D9A521", "#EF4444"]
    let chipTopFromTop = CGFloat(h) * 0.33
    var cx: CGFloat = 90
    for hexc in chipColors {
        let cw: CGFloat = 150, ch: CGFloat = 90
        let rect = CGRect(x: cx, y: CGFloat(h) - chipTopFromTop - ch, width: cw, height: ch)
        c.setFillColor(hex(hexc).copy(alpha: 0.18)!)
        c.addPath(CGPath(roundedRect: rect, cornerWidth: 20, cornerHeight: 20, transform: nil)); c.fillPath()
        cx += cw + 60
    }
    return c.makeImage()!
}

// MARK: - 합성

// 인자: input output "title" "subtitle" cropX cropY cropW cropH [darkCard:0|1]
let args = CommandLine.arguments
let inputPath = args.count > 1 ? args[1] : nil
let outputPath = args.count > 2 ? args[2]
    : FileManager.default.currentDirectoryPath + "/marketing_structure_iphone.png"
let title = args.count > 3 ? args[3] : Config.title
let subtitle: String? = args.count > 4 ? (args[4].isEmpty ? nil : args[4]) : Config.subtitle
func argF(_ i: Int) -> CGFloat? { args.count > i ? CGFloat(Double(args[i]) ?? .nan) : nil }
let cropNorm: CGRect = {
    if let x = argF(5), let y = argF(6), let w = argF(7), let h = argF(8),
       x.isFinite, y.isFinite, w.isFinite, h.isFinite {
        return CGRect(x: x, y: y, width: w, height: h)
    }
    return Config.cropNorm
}()
let darkCard = args.count > 9 && (args[9] == "1" || args[9].lowercased() == "dark")

let shot: CGImage = {
    if let p = inputPath, let img = loadImage(p) { return img }
    fputs("ℹ️ 입력 스크린샷 없음 → 더미 화면으로 검증\n", stderr)
    return makeDummyScreenshot()
}()

let W = Config.canvas.width, H = Config.canvas.height

// 1) 배경 그라데이션
let grad = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
                      colors: [Config.bgTop, Config.bgBottom] as CFArray,
                      locations: [0, 1])!
ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: H), end: CGPoint(x: 0, y: 0), options: [])

// 2) crop 계산 (공통)
let cn = cropNorm
let cropPx = CGRect(x: CGFloat(shot.width) * cn.minX,
                    y: CGFloat(shot.height) * cn.minY,
                    width: CGFloat(shot.width) * cn.width,
                    height: CGFloat(shot.height) * cn.height)
let crop = shot.cropping(to: cropPx)
if ProcessInfo.processInfo.environment["DUMP_CROP"] != nil, let c = crop { savePNG(c, to: "/tmp/crop_preview.png") }
let cropAspect = cropPx.height / cropPx.width

// 폰 목업 그리기 (베젤 + 화면 aspect-fill)
func drawPhone(_ frameRect: CGRect) {
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -24), blur: 60, color: hex("#000000").copy(alpha: 0.25))
    ctx.setFillColor(Config.bezelColor)
    ctx.addPath(roundedPath(frameRect, Config.frameCorner)); ctx.fillPath()
    ctx.restoreGState()
    let screenRect = frameRect.insetBy(dx: Config.bezel, dy: Config.bezel)
    ctx.saveGState()
    ctx.addPath(roundedPath(screenRect, Config.frameCorner - Config.bezel)); ctx.clip()
    let sA = CGFloat(shot.width) / CGFloat(shot.height)
    let scrA = screenRect.width / screenRect.height
    var dr = screenRect
    if sA > scrA {
        let nw = screenRect.height * sA
        dr = CGRect(x: screenRect.midX - nw/2, y: screenRect.minY, width: nw, height: screenRect.height)
    } else {
        let nh = screenRect.width / sA
        dr = CGRect(x: screenRect.minX, y: screenRect.midY - nh/2, width: screenRect.width, height: nh)
    }
    ctx.draw(shot, in: dr)
    ctx.restoreGState()
}

// 강조 카드 그리기 (crop 확대 + 카드 배경/그림자)
func drawCallout(_ calloutRect: CGRect) {
    guard let crop = crop else { return }
    let pad: CGFloat = 40
    let cardRect = calloutRect.insetBy(dx: -pad, dy: -pad)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 48, color: hex("#000000").copy(alpha: 0.3))
    ctx.setFillColor(darkCard ? hex("#1C1C1E") : hex("#FFFFFF"))
    ctx.addPath(roundedPath(cardRect, 44)); ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(roundedPath(calloutRect, 22)); ctx.clip()
    ctx.draw(crop, in: calloutRect)
    ctx.restoreGState()
}

let darkText = hex("#26211A")
let subColor = hex("#8A7B5C")

if Config.isIPad {
    // ===== iPad 가로 (2752×2064): 폰 오른쪽, 캡션+강조 왼쪽 =====
    let frameW: CGFloat = 804
    let frameH = (frameW - Config.bezel * 2) / Config.screenAspect + Config.bezel * 2
    let frameTop = (H - frameH) / 2
    let frameX = W - frameW - 210
    drawPhone(topRect(frameX, frameTop, frameW, frameH))

    let lx: CGFloat = 190
    let tTop: CGFloat = 470
    let tH = drawText(title, fontName: "AppleSDGothicNeo-Bold", size: 128,
                      color: darkText, centerX: lx, top: tTop, leftAligned: true)
    if let sub = subtitle {
        drawText(sub, fontName: "AppleSDGothicNeo-SemiBold", size: 60,
                 color: subColor, centerX: lx, top: tTop + tH + 36, leftAligned: true)
    }
    // 강조 카드: 폰 왼쪽 가장자리에 겹쳐 튀어나오게
    let cw: CGFloat = 1340
    let ch = cw * cropAspect
    let cx = frameX - cw + 360
    let cTop = (H - ch) / 2 + 120
    drawCallout(topRect(cx, cTop, cw, ch))
} else {
    // ===== iPhone 세로 (1242×2688): 캡션 위, 폰 아래, 강조 폰 위로 =====
    let titleTop: CGFloat = 170
    let tH = drawText(title, fontName: "AppleSDGothicNeo-Bold", size: 92,
                      color: darkText, centerX: W/2, top: titleTop)
    if let sub = subtitle {
        drawText(sub, fontName: "AppleSDGothicNeo-SemiBold", size: 46,
                 color: subColor, centerX: W/2, top: titleTop + tH + 28)
    }
    let frameW: CGFloat = 860
    let frameH = (frameW - Config.bezel * 2) / Config.screenAspect + Config.bezel * 2
    let frameX = (W - frameW) / 2
    let frameTop: CGFloat = 720
    drawPhone(topRect(frameX, frameTop, frameW, frameH))

    let calloutW: CGFloat = 1100
    let calloutH = calloutW * cropAspect
    let calloutX = (W - calloutW) / 2
    let calloutTop = frameTop - calloutH * 0.45
    drawCallout(topRect(calloutX, calloutTop, calloutW, calloutH))
}

// 5) 저장
guard let out = ctx.makeImage() else { fputs("❌ 합성 실패\n", stderr); exit(1) }
savePNG(out, to: outputPath)
print("✅ 생성: \(outputPath)  (\(Int(W))×\(Int(H)))")
