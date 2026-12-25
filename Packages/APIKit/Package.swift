// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "APIKit",
    defaultLocalization: "ja",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "APICore", targets: ["APICore"]),
    ],
    dependencies: [
        // シリーズ共有のコード（隣に置いた watashi-no-kihon）
        .package(path: "../../../watashi-no-kihon"),
    ],
    targets: [
        /// 集計と接続テスト。UI に依存しない
        .target(name: "APICore", dependencies: [.product(name: "SeriesShared", package: "watashi-no-kihon")]),
        .testTarget(name: "APICoreTests", dependencies: ["APICore", .product(name: "SeriesShared", package: "watashi-no-kihon")]),
    ]
)
