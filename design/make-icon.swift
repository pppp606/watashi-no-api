// 「私のAPI」アプリアイコン（1024px）を書き出す：swift design/make-icon.swift <出力先.png> [案]
// 採用は f（鍵穴の一筆書き）。ほかは検討した案
// シリーズ共通の型：白地に、太いペンで一筆書きした黒い線だけ。角丸はiOSがかける
import AppKit

let args = CommandLine.arguments
let out = args.count > 1 ? args[1] : "AppIcon.png"
let variant = args.count > 2 ? args[2] : "f"
let size = 1024
let s = CGFloat(size) / 120

// ICON_LAYER=1 のときは線だけを透明な地に描く（Icon Composer 形式 AppIcon.icon の層。白地は icon.json の fill で塗る）
let layerOnly = ProcessInfo.processInfo.environment["ICON_LAYER"] == "1"
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!,
                    bitmapInfo: (layerOnly ? CGImageAlphaInfo.premultipliedLast : CGImageAlphaInfo.noneSkipLast).rawValue)!
ctx.translateBy(x: 0, y: CGFloat(size)); ctx.scaleBy(x: 1, y: -1)
if !layerOnly {
    ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
}

let p = CGMutablePath()
func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * s, y: y * s) }
func c(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat, _ x: CGFloat, _ y: CGFloat) { p.addCurve(to: pt(x, y), control1: pt(x1, y1), control2: pt(x2, y2)) }
var width: CGFloat = 11

switch variant {
case "a":
    // 鍵：持ち手の輪を書いてそのまま軸へ抜け、先で歯を2つ刻む（輪は書き始めと交差する）
    p.move(to: pt(48, 72))
    c(22, 70, 14, 50, 26, 40)
    c(36, 31, 54, 36, 54, 52)
    c(55, 58, 62, 60, 70, 60)
    c(80, 60, 92, 59.5, 102, 60)
    c(102, 64, 102.5, 70, 102, 74)
    c(99, 74.5, 96, 74.5, 93, 74)
    c(93, 71, 93, 68, 93, 66)
    c(91, 66, 88, 66, 85, 66)
    c(85, 69, 85, 72, 85, 75)
case "b":
    // 鍵：ゆるい手書き。輪をくるりと回して軸を伸ばし、先を折り返して歯にする
    p.move(to: pt(40, 46))
    c(28, 44, 20, 54, 24, 64)
    c(28, 74, 42, 76, 48, 68)
    c(54, 60, 50, 46, 40, 46)
    c(52, 50, 60, 58, 72, 58)
    c(84, 58, 94, 57, 100, 58)
    c(101, 63, 101, 69, 100, 74)
    c(96, 73, 92, 70, 90, 66)
case "c":
    // 鍵穴：丸い頭と、下へ広がる胴をひと続きの輪郭で
    p.move(to: pt(53, 66))
    c(44, 61, 41, 51, 45, 43)
    c(50, 34, 68, 33, 74, 43)
    c(79, 51, 76, 61, 67, 66)
    c(70, 75, 73, 84, 75, 92)
    c(65, 93, 55, 93, 45, 92)
    c(47, 84, 50, 75, 53, 66)
    width = 11
case "d":
    // プラグ：コードの曲線から差し込み口へ、先に2本の歯
    p.move(to: pt(16, 96))
    c(30, 98, 34, 78, 46, 76)
    c(52, 75, 56, 72, 58, 66)
    c(56, 60, 56, 52, 58, 46)
    c(64, 40, 72, 40, 78, 46)
    c(80, 52, 80, 60, 78, 66)
    c(74, 70, 64, 70, 58, 66)
    p.move(to: pt(64, 44)); c(64, 36, 64, 30, 64, 24)
    p.move(to: pt(73, 44)); c(73, 36, 73, 30, 73, 24)
case "e":
    // 波括弧：{ } をつないだ一筆（API・コードの記号）
    p.move(to: pt(44, 26))
    c(32, 26, 34, 38, 34, 48)
    c(34, 56, 30, 60, 24, 60)
    c(30, 60, 34, 64, 34, 72)
    c(34, 82, 32, 94, 44, 94)
    c(58, 94, 62, 26, 76, 26)
    c(88, 26, 86, 38, 86, 48)
    c(86, 56, 90, 60, 96, 60)
    c(90, 60, 86, 64, 86, 72)
    c(86, 82, 88, 94, 76, 94)
case "f":
    // 鍵穴：左下から脚を上げ、頭の輪をいびつに手で回して、脚の付け根の手前で止める（輪は閉じない）
    p.move(to: pt(40, 98))
    c(44, 86, 48, 76, 52, 66)
    c(40, 60, 35, 44, 44, 33)
    c(54, 22, 74, 24, 80, 38)
    c(85, 50, 79, 61, 68, 65)
case "g":
    // 鍵：持ち手の輪を回して、軸を斜め右上へ。先をくいっと曲げて歯にする
    p.move(to: pt(46, 76))
    c(40, 66, 24, 66, 18, 78)
    c(12, 90, 22, 104, 36, 102)
    c(48, 100, 54, 88, 46, 76)
    c(60, 62, 76, 44, 92, 28)
    c(96, 32, 100, 36, 104, 41)
default: break
}

ctx.addPath(p)
ctx.setStrokeColor(CGColor(srgbRed: 0x14/255, green: 0x14/255, blue: 0x14/255, alpha: 1))
ctx.setLineWidth(width * s)
ctx.setLineCap(.round); ctx.setLineJoin(.round)
ctx.strokePath()

let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote \(out)")
