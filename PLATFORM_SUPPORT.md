# Platform support

RepoDoctor is currently a native SwiftUI/AppKit macOS application.

| Platform | Status | Notes |
| --- | --- | --- |
| macOS Apple Silicon | Supported | arm64 app archive is produced by GitHub Actions |
| macOS Intel | Source build | Build with a matching Swift toolchain and target |
| Windows | Planned | Requires a separate Windows UI implementation |
| Linux | Planned | Requires a separate Linux UI implementation |

The project does not publish pretend Windows or Linux binaries. The release workflow only publishes a verified macOS Apple Silicon artifact.
