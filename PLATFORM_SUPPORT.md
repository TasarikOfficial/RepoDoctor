# Platform support

RepoDoctor is currently a native SwiftUI/AppKit macOS application.

| Platform | Status | Notes |
| --- | --- | --- |
| macOS Apple Silicon | Supported | `.dmg` drag-to-install image and `.zip` archive |
| macOS Intel | Source build | Build with a matching Swift toolchain and target |
| Windows | CLI supported | `repodoctor.exe` is built by GitHub Actions |
| Linux | CLI supported | x64 `.deb` and `.tar.gz` packages |

Windows/Linux CLI reports public GitHub metadata as JSON and never executes repository source or install scripts. The premium SwiftUI/AppKit interface remains macOS-only.
