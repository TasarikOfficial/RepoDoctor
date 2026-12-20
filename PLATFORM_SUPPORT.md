# Platform support

RepoDoctor is currently a native SwiftUI/AppKit macOS application.

| Platform | Status | Notes |
| --- | --- | --- |
| macOS Apple Silicon | Supported | arm64 app archive is produced by GitHub Actions |
| macOS Intel | Source build | Build with a matching Swift toolchain and target |
| Windows | CLI supported | `repodoctor.exe` is built by GitHub Actions |
| Linux | CLI supported | `repodoctor` x64 tarball is built by GitHub Actions |

Windows/Linux CLI reports public GitHub metadata as JSON and never executes repository source or install scripts. The premium SwiftUI/AppKit interface remains macOS-only.
