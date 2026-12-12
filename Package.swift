// swift-tools-version:5.9
import PackageDescription

// Platformdan bağımsız Domain + Data katmanları ve Onboarding Presentation (ViewModel + Contract) katmanını `swift test` ile test etmek için (UI hariç).
let package = Package(
    name: "YdsCore",
    platforms: [.macOS(.v13), .iOS(.v16)],
    products: [.library(name: "YdsCore", targets: ["YdsCore"])],
    targets: [
        .target(name: "YdsCore", path: "YdsApp", sources: ["Domain", "Data", "Presentation/Onboarding", "Presentation/WeeklyCheckIn", "Presentation/MockExam", "Presentation/Root", "Presentation/Dashboard", "Presentation/MistakeVault", "Presentation/MicroSprint", "Presentation/SentenceXRay", "Presentation/Vocab3D"]),
        .testTarget(name: "YdsCoreTests", dependencies: ["YdsCore"], path: "YdsAppTests")
    ]
)
