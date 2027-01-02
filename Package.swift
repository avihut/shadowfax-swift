// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Shadowfax",
    defaultLocalization: "en",
    platforms: [.iOS(.v18), .macOS(.v26)],
    // A product's name is letters only: tools/absent.sh reads them so.
    products: [
        .library(name: "Shadowfax", targets: ["Shadowfax"]),
        .library(name: "ShadowfaxReports", targets: ["ShadowfaxReports"]),
        .library(name: "ShadowfaxDiagnostics", targets: ["ShadowfaxDiagnostics"]),
    ],
    targets: [
        // NO TARGET OF THIS PACKAGE MAY HAVE RESOURCES. An app that links a target by its object file, the way that
        // keeps it out of a store build (docs/keeping-it-out.md), gets no resource bundle copied, and code that looks
        // for its bundle stops the app. Words go through Words.swift. A test fails if one is given any.
        .target(name: "Shadowfax", exclude: ["Shadowfax.xcstrings"]),
        // The ready-made diagnostics. It depends on the core alone. Beside what any app's extension can use, it takes
        // the package's `Language` for its words (AGENTS.md, "Everything is an extension").
        .target(name: "ShadowfaxDiagnostics", dependencies: ["Shadowfax"]),
        .testTarget(name: "ShadowfaxTests", dependencies: ["Shadowfax", "ShadowfaxDiagnostics", "ShadowfaxReports"]),
        // Reporting: the composer and the report it makes. It depends on the core alone.
        .target(name: "ShadowfaxReports", dependencies: ["Shadowfax"]),
        .testTarget(name: "ShadowfaxReportsTests", dependencies: ["Shadowfax", "ShadowfaxReports"]),
    ],
)
