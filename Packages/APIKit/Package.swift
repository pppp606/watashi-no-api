// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "APIKit",
    defaultLocalization: "ja",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "SeriesShared", targets: ["SeriesShared"]),
        .library(name: "APICore", targets: ["APICore"]),
        .library(name: "WatashiUI", targets: ["WatashiUI"]),
    ],
    targets: [
        /// シリーズで共有するもの（キー、利用の記録、単価、上限）。各アプリに同じファイルを写す
        .target(name: "SeriesShared"),
        /// 集計と接続テスト。UI に依存しない
        .target(name: "APICore", dependencies: ["SeriesShared"]),
        /// 「私の〇〇」シリーズ共通のデザイントークンと汎用コンポーネント（「私のラン」から複製）
        .target(name: "WatashiUI"),
        .testTarget(name: "APICoreTests", dependencies: ["APICore", "SeriesShared"]),
    ]
)
