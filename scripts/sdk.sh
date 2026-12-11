# 빌드에 쓸 macOS SDK를 고른다. test.sh가 `source scripts/sdk.sh`로, build.sh(bash)는 zsh로 실행해 SDKROOT만 받아 쓴다.
# Gitty의 scripts/sdk.sh와 같은 내용.
#
# macOS 27.2의 Command Line Tools(Swift 6.4.2)는 기본 SDK(MacOSX27.2)의 SwiftUI가 쓰는 매크로 플러그인
# (SwiftUIMacros)을 함께 주지 않아서, `@State` 하나만 있어도 빌드가 안 된다(Xcode에는 있음).
# 그래서 기본 SDK로 SwiftUI `@State`를 확인해 보고, 안 되면 설치된 SDK 중 되는 가장 새 것을 SDKROOT로 쓴다.
# 직접 정하고 싶으면 SDKROOT를 미리 넣고 실행한다.

if [[ -z "$SDKROOT" ]]; then
    _probe_dir=$(mktemp -d)
    print -r -- 'import SwiftUI
struct Probe: View { @State var n = 0; var body: some View { Text("\(n)") } }' > "$_probe_dir/probe.swift"

    _sdk_ok() { SDKROOT="$1" swiftc -typecheck "$_probe_dir/probe.swift" >/dev/null 2>&1 }

    if ! _sdk_ok ""; then
        # Command Line Tools는 <dev>/SDKs, Xcode는 <dev>/Platforms/MacOSX.platform/Developer/SDKs
        _dev="$(xcode-select -p 2>/dev/null || true)"
        _sdk_dir="$_dev/SDKs"
        [[ -d "$_sdk_dir" ]] || _sdk_dir="$_dev/Platforms/MacOSX.platform/Developer/SDKs"
        # 버전이 붙은 SDK(MacOSX26.5.sdk 등)를 새 것부터
        for _sdk in ${(On)$(ls -d "$_sdk_dir"/MacOSX[0-9]*.sdk 2>/dev/null)}; do
            if _sdk_ok "$_sdk"; then
                export SDKROOT="$_sdk"
                echo "기본 SDK로는 SwiftUI를 빌드할 수 없어서 $(basename "$_sdk")로 빌드해요."
                break
            fi
        done
        [[ -n "$SDKROOT" ]] || echo "SwiftUI를 빌드할 수 있는 SDK를 찾지 못했어요. Command Line Tools를 다시 설치해 보세요." >&2
    fi
    rm -rf "$_probe_dir"
    unset -f _sdk_ok
fi
