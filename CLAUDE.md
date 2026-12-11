> 문서·UI 규칙은 ../mac-app/STYLE.md를 따른다. 다르게 할 때는 여기에 이유를 적는다.

# Mdy

Finder에서 더블클릭으로 여는 마크다운 뷰어 겸 편집기. SwiftUI `DocumentGroup` 문서 앱(Dock 앱)이고, 미리보기는 WKWebView, 훑어보기 확장이 따로 있다.
Xcode 없이 Command Line Tools의 `swiftc`로 빌드한다(SwiftPM·Xcode 프로젝트 없음).

## 명령

```bash
./scripts/test.sh                 # 자체 점검: 번역 빠짐, 공통 파일, JS 문법, 편집기 동작 시험
./build.sh install                # 이 Mac에 설치(/Applications), .md 기본 앱 지정, 훑어보기 등록
./scripts/build-app.sh            # 유니버설(arm64+x86_64) build/Mdy.app + build/Mdy-<버전>.dmg(+.sig)
./scripts/release.sh              # 점검 → dmg + .sig → 태그 push → gh release (main에서만, 하기 전에 사용자 확인)
python3 scripts/l10n.py keys      # 번역 키 목록·빠진 번역
python3 scripts/l10n.py wrap      # 새 한국어 화면 글자를 tr("…")로 감싸기
./scripts/fetch_vendor.sh         # KaTeX·Mermaid 다시 받기 (Resources/vendor)
swift scripts/make_icon.swift <iconset> [docs/images/icon.png]   # 아이콘 다시 그리기
```

## 구조

- `Sources/` 앱. `DocumentSession`이 창 하나의 `EditorController`(NSTextView, TextKit 1)와 `PreviewController`(WKWebView)를 잇는다.
  위치 표시·스크롤 동기화는 markdown.js가 HTML에 남기는 `data-line`/`data-line-end`(원본 줄 번호, 0부터)로 맞춘다.
- `Resources/preview.html` 미리보기 페이지. `markdown.js`(변환기), `highlight.js`(코드 색칠), `convert.js`(HTML→마크다운)를 앱이 `/*MARKDOWN_JS*/` 자리에 넣는다.
- `QuickLook/` Finder 훑어보기(데이터 기반, JavaScriptCore로 markdown.js 실행, 스크립트 없음).
- `Resources/vendor` KaTeX·Mermaid(MIT). 미리보기는 파일을 직접 못 읽어서 앱이 `needLib` 메시지를 받으면 내용을 `mdyProvideLib`로 넘긴다(eval로 실행하면 Mermaid가 시작하지 못함).
- `Resources/Templates/{ko,en}` 기본 템플릿, `Resources/Help.md`·`Help.en.md` 도움말(모든 문법 예제 겸용).

## 지켜야 할 것

- **미리보기 보안**: preview.html의 CSP(nonce)는 앱이 불러올 때마다 새 nonce로 바꾼다. 새로 만드는 `<script>`에는 `NONCE`를 붙인다. `sanitize()`를 거치지 않은 HTML을 문서에 넣지 않는다.
  링크는 `LinkSafety`로만 연다(실행 파일은 막고, http·https·mailto 말고는 묻는다). git은 `GitBase`의 안전한 옵션(`cat-file`, fsmonitor·hooks 끔)으로만 부른다.
- **화면 글자**: 한국어 원문을 `tr("…")`로 감싸고 영어는 `Resources/en.json`. 미리보기 안의 글자는 `PreviewController.pageStrings`와 preview.html의 `T('…')`. 말투는 ~어요/~해요.
- **공통 파일**: `Sources/AppUpdater.swift`, `Sources/AppAbout.swift`는 `../mac-app/shared` 복사본. 여기서 고치지 않는다(l10n.py도 건드리지 않게 빼 두었다).
- **업데이트 서명 키**: 비밀 키는 로그인 키체인 "Mdy Update Signing"(백업 `~/.config/mdy/update-signing.key`). 공개 키는 Info.plist `MdyUpdatePublicKey`.
  **읽어서 출력하거나 커밋하지 않는다.**
- **앱 안 파일 이름은 ASCII만**: Finder가 dmg에서 앱을 복사할 때 한글 파일 이름을 다른 유니코드 꼴(NFD)로 바꿔 써서 서명이 깨지고, 다른 Mac에서 "손상되었다"며 열리지 않았다(0.1.0·0.1.1, 템플릿 이름 때문). 템플릿은 `meeting.md` 같은 영문 이름 + `names.json`의 보이는 이름. `build.sh`와 `test.sh`가 ASCII가 아닌 이름을 막는다. 시험은 `ditto`·`cp`가 아니라 **Finder로 복사한 앱**으로 한다.
- **앱 서명**: ad-hoc 서명은 Gitty와 같게(hardened runtime 없이, 서명 조건은 번들 ID). hardened runtime은 Apple 인증서(`MDY_SIGN_IDENTITY`)로 서명할 때만.
- **GitHub에 올리기(push)와 새 버전 내기(release)는 하기 전에 꼭 사용자에게 확인받는다.**

## 공통 규칙과 다른 점 (이유)

- **번역은 `L()` 대신 `tr()` + en.json**: 같은 Dock 앱인 Gitty와 같은 방식(문자열 보간을 그대로 키로 쓸 수 있음).
- **업데이트 키 도구 이름 `scripts/update-signing.swift`**: Gitty에서 가져와 키체인에 키를 둔다(STYLE의 `sign-update.swift`와 이름만 다름).
- **설정에 단축키 탭 없음**: 전역 단축키가 없고 메뉴 단축키만 있어서. 탭은 일반 · 편집기 · 미리보기 · 정보.
- **Intel도 지원**: 문서 앱이라 Gitty처럼 유니버설로 낸다.
- **빌드 스크립트가 `build.sh` + `scripts/build-app.sh`**: SwiftPM 없이 swiftc로 앱·훑어보기 확장을 따로 컴파일하고 lipo로 합친다. `build.sh install`은 개발용 설치.

## 릴리스 순서

Info.plist 버전(+`CFBundleVersion`) 올리기 → `docs/releases/v<버전>.md` → `CHANGELOG.md`·`CHANGELOG.en.md` 맨 위 → `./scripts/test.sh` → 커밋·main push → `./scripts/release.sh`.

## 지금 상태 (2026-12-11)

- **작업 Mac**: 2026-12-06부터 **이 Mac 한 대에서만** 작업한다(가상 머신, macOS 27.2.1, Apple 실리콘). 처음 작업한 Mac은 없앤다.
  `~/Developer`에 `Mdy`·`Gitty`·`Epp`·`mac-app`이 다 있고, 세 앱의 업데이트 서명 키도 모두 이 Mac에 있으며 각 앱의 공개 키와 맞는 것을 확인했다(Gitty 0.2.4·Epp 0.1.9도 이 Mac에서 냄).
- **업데이트 서명 키**: 키체인 "Mdy Update Signing" + `~/.config/mdy/update-signing.key`(권한 600). `update-signing.swift public-key`가 `Resources/Info.plist`의 `MdyUpdatePublicKey`와 같다.
  서명은 키체인에서만 읽는다. **`keygen`은 실행하지 않는다**(새 키가 생겨 기존 사용자가 업데이트를 못 받음).
- **배포**: GitHub `eddieee-git/mac-app-mdy`(공개). 최신 릴리스 **v0.1.5** (2026-12-11): 자막 파일(.srt·.vtt) 열기, 마크다운이 아닌 파일은 미리보기 줄바꿈 그대로. 그 전 v0.1.4(2026-12-09): F5 새로 고침, 미리보기 로컬 그림·탭으로 열기·다시 불러오기 "수정됨"·Word 내보내기 다이어그램 고침.
  - 0.1.5 확인함: 내려받은 dmg·.sig가 빌드와 SHA-256 같음, 업데이트 서명 검증, dmg 안 앱 서명 정상·유니버설·파일 이름 ASCII. 0.1.4 → 0.1.5 앱 안 업데이트는 아직 안 해 봄.
  - 확인함: 내려받은 dmg·.sig가 빌드와 SHA-256 같음, 업데이트 서명 검증, dmg 안 앱 서명 정상·유니버설·파일 이름 ASCII.
  - **앱 안 업데이트 확인함**: 0.1.3 → "Check for Updates…" → 0.1.4 설치·다시 실행(서명 정상, 훑어보기 0.1.4). 0.1.2 → 0.1.3도 같은 방법으로 확인했었다.
  - 0.1.0·0.1.1은 Finder로 설치하면 "손상되었다"며 열리지 않았다(앱 안 한글 템플릿 이름 → Finder가 NFD로 바꿔 서명이 깨짐). 0.1.2에서 고쳤다. 0.1.1의 설명(hardened runtime 때문)은 틀린 진단이었다.
  - 사용자의 다른 Mac(macOS 26.7.3)에서 0.1.2가 열리는지는 답을 못 받았다.
  - 릴리스 때 사용자의 커밋 안 한 변경(`README.en.md`, `images/`)은 `git stash`로 잠깐 치웠다가 되돌렸다(release.sh가 깨끗한 작업 폴더를 요구함). 그 변경은 사용자 것이라 커밋하지 않았다.
- **끌어다 놓기(0.1.3)**: 판단 로직(문서만 열고, 이미지가 섞이면 예전처럼 편집기로)은 `Tests/harness`에 시험을 넣었다. **Finder에서 실제로 끌어다 놓아 보는 확인은 아직 못 했다**:
  2026-12-06에는 이 가상 머신에서 computer-use의 전체 화면 캡처가 "display unavailable"로 안 됐다. **macOS 27.2.1로 올린 뒤(2026-12-09)에는 전체 화면 조작이 된다**(F5 시험에 씀). 이제 끌어다 놓기도 시험할 수 있다.
- **형제 앱**: `mac-app`이 세 앱(Epp · Gitty · Mdy) 기준으로 정리됐다. Mdy의 `AppAbout.swift`는 그 공통 목록.
- **실제 화면 확인 (2026-12-06, computer-use app_* 도구, 개발 빌드)**: 시작 창(템플릿으로 새 문서), 툴바, 사이드바(개요), 설정 네 탭, 탭 여러 개, 다른 앱에서 바뀐 파일(충돌 막대 포함), PDF·Word 내보내기, 프린트 창, Finder 훑어보기(갤러리 보기)를 실제 창에서 봤다.
  그때 찾아 고친 것(**0.1.4로 냄**):
  - **미리보기 로컬 그림이 전부 깨짐**: `loadHTMLString(baseURL: 문서 폴더)`로는 WebKit이 그 폴더를 못 읽는다(단독 시험으로 확인, `loadFileURL`만 됨). → `LocalFileScheme`(`mdy-file://local/<폴더>/`를 기준 주소로, 그림·소리·영상 확장자만 내줌). 링크는 `decidePolicyFor`에서 파일 주소로 되돌린다. 원문 `src`는 그대로라 내보내기·복사는 영향 없음.
  - **문서가 탭이 아니라 새 창으로 열림**("탭으로 열기" 기본 켬인데도): `WindowAccessor`가 창이 뜬 뒤에 `tabbingMode`를 정해서 늦었다. → `DocumentTabs.configure`가 처음 한 번 기존 문서 창에 `addTabbedWindow`.
  - **다른 앱에서 바뀐 파일을 불러오면 "수정됨"으로 표시**(닫을 때 괜히 저장을 물음): 바인딩에 글을 넣어서. → `NSDocument.revert(toContentsOf:ofType:)`.
  - **Word·RTF 내보내기에 Mermaid의 CSS 글자가 찍힘**: → 서식 있는 HTML에서 다이어그램을 Mermaid 원문 코드 블록으로(수식이 TeX인 것과 같게). 도움말 문장도 고침.
  - **새 기능: F5 새로 고침**(2026-12-09, 보기 → 새로 고침): 원본은 디스크에서 다시 읽고(저장 안 한 수정이 있으면 먼저 물음), 미리보기는 페이지를 처음부터 다시 불러와 그림·다이어그램을 다시 그림.
    WebKit이 같은 주소의 그림을 기억해서, 새로 고칠 때마다 기준 주소 호스트를 `local2`, `local3`…으로 바꿔 그림을 다시 읽게 함(`LocalFileScheme.baseURL(generation:)`).
    실제 창에서 확인함: 미리보기에 포커스 두고 F5 → 바꾼 그림이 보임, 원본에 포커스 두고 수정 뒤 F5 → 확인 창 → 취소면 수정 유지, 새로 고침이면 디스크 내용·"수정됨" 사라짐.
  못 본 것: 사이드바 파일·검색 탭(배경에서 눌리지 않는 세그먼트), Finder에서 끌어다 놓기(전체 화면 조작 불가).
  알려진 제한: Word 내보내기에 그림이 들어가지 않음(macOS 변환기), Finder 훑어보기에서 로컬 그림이 깨짐(데이터 기반 HTML이라 파일을 못 읽음, 그림을 첨부로 넘겨야 함).

- **텍스트·자막 파일(2026-12-11, 0.1.5로 냄)**: `.srt`(macOS에 종류가 없어 `com.eddieee.mdy.subrip`로 선언)·`.vtt`(`org.w3.webvtt`)를 열고 저장할 수 있게 함. 다른 앱이 .srt를 다른 UTI로 선언했을 때를 위해 `UTType.subtitles`에 확장자로 찾은 종류도 넣음.
  마크다운 확장자(`PreviewController.markdownExtensions`)가 아닌 파일은 미리보기가 `plain` 옵션으로 해석 없이 빈 줄 단위 덩어리(`.mdy-plain`, 줄바꿈 그대로)로 보여 줌. 제목 없는 새 문서는 마크다운.
  실제 창에서 확인함: .txt·.srt·.vtt 열기(탭), 미리보기 줄바꿈 유지·`#`/`<i>`를 해석 안 함, .vtt 고쳐 저장하면 .vtt 그대로, .md는 예전처럼 마크다운.
  아직 그대로인 것: 텍스트 파일에도 원본 편집기의 마크다운 색칠·사이드바 개요(`#` 줄)·제목 접기가 나옴.
- **macOS 27.2 Command Line Tools 빌드 문제(2026-12-11)**: 기본 SDK(MacOSX27.2)의 SwiftUI `@State`가 매크로가 되었는데 매크로 플러그인(SwiftUIMacros)이 Xcode에만 있어서 빌드가 안 됨.
  → `scripts/sdk.sh`(Gitty에서 가져옴): 기본 SDK로 `@State`가 안 되면 설치된 SDK 중 되는 가장 새 것(지금 MacOSX26.5)을 SDKROOT로. test.sh는 source, build.sh(bash)는 zsh로 실행해 SDKROOT만 받음.
  Command Line Tools가 옛 SDK를 지우면 다시 안 될 수 있음(그때는 Xcode 설치 또는 `@State` 대신 다른 저장 방식).

## 남은 일

1. 다른 Mac에서 0.1.2를 Firefox로 받아 Finder로 설치 → 보통 경고 → 그래도 열기로 열리는지 사용자 확인.
2. 실제 창에서 아직 못 본 것: Finder에서 창에 `.md`·그림 끌어다 놓기, 사이드바 파일·검색 탭(이제 전체 화면 조작이 되니 시험 가능).
3. Finder 훑어보기에서 로컬 그림 보이게: `QLPreviewReply`의 `attachments`로 그림을 넘기고 `src`를 `cid:`로 바꾸기.
4. README 스크린샷 `docs/images/main.png`(개인 내용이 안 보이게 사용자가 찍기), README 머리에 연결.
5. Apple 공증은 하지 않는다(가족 규칙). 첫 실행 경고는 README·릴리스 노트로 안내.
