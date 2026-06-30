fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## iOS

### ios screenshots

```sh
[bundle exec] fastlane ios screenshots
```

App Store 스크린샷 자동 촬영 (fastlane snapshot)

### ios upload_metadata

```sh
[bundle exec] fastlane ios upload_metadata
```

메타데이터 App Store Connect 업로드 (바이너리 제외)

### ios beta

```sh
[bundle exec] fastlane ios beta
```

TestFlight 빌드 업로드

### ios release

```sh
[bundle exec] fastlane ios release
```

App Store 심사 제출

### ios submit

```sh
[bundle exec] fastlane ios submit
```

이미 TestFlight에 올라간 빌드를 App Store 심사 제출 (재빌드/재업로드 안 함)

### ios screenshots_and_upload

```sh
[bundle exec] fastlane ios screenshots_and_upload
```

스크린샷 촬영 → App Store Connect 업로드 전체 실행

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
