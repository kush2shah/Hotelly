# Hotelly - Development Commands

## Building
```bash
# Open in Xcode
open Hotelly/Hotelly.xcodeproj

# Build via command line
xcodebuild -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 15' build
```

## Testing
```bash
# Run unit tests
xcodebuild -project Hotelly/Hotelly.xcodeproj -scheme Hotelly -destination 'platform=iOS Simulator,name=iPhone 15' test
```

## Linting/Formatting
No SwiftLint or swift-format configuration detected. Consider adding `.swiftlint.yml` for consistency.

## Git
Standard git workflow on `main` branch.

## System Commands (macOS)
- `ls` - list files
- `find . -name "*.swift"` - find Swift files
- `grep -r "pattern" .` - search in files
- `cd` - change directory
