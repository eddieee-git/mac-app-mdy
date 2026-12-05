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

## 지금 상태 (2026-12-06)

- **작업 Mac**: 2026-12-06부터 **이 Mac 한 대에서만** 작업한다(macOS 26.6.2, Apple 실리콘). 처음 작업한 Mac은 이제 없다.
  `~/Developer`에 `Mdy`·`Epp`·`mac-app`을 받았다(Gitty는 아직 없음). `./scripts/test.sh` 전부 통과(공통 파일도 `mac-app/shared`와 같음), `./build.sh install`로 개발 빌드를 `/Applications/Mdy.app`에 설치했다.
- **업데이트 서명 키**: 2026-12-06 사용자가 이 Mac에 옮겼다(키체인 "Mdy Update Signing" + `~/.config/mdy/update-signing.key`, 권한 600). `update-signing.swift public-key`가 `Resources/Info.plist`의 `MdyUpdatePublicKey`와 같고, 시험 파일 서명→검증도 통과. 이제 이 Mac에서 릴리스할 수 있다.
  서명은 키체인에서만 읽는다. **`keygen`은 실행하지 않는다**(새 키가 생겨 기존 사용자가 업데이트를 못 받음).
- **배포**: GitHub `eddieee-git/mac-app-mdy`(공개). 최신 릴리스 **v0.1.2** (dmg + .sig). 0.1.0·0.1.1은 Finder로 설치하면 "손상되었다"며 열리지 않는 문제가 있었다(앱 안 한글 템플릿 이름 → Finder가 NFD로 바꿔 서명이 깨짐). 0.1.2에서 고쳤다.
  - 0.1.1의 설명(hardened runtime 때문)은 틀린 진단이었고, 0.1.2 릴리스 노트와 위 "지켜야 할 것"에서 바로잡았다.
  - 처음 Mac에서 GitHub의 0.1.2를 받아 **Finder로 복사**한 앱이 서명 정상, Firefox 격리 표시로 열면 보통 경고("Apple could not verify…", 그래도 열기 가능)까지 확인.
  - **사용자의 다른 Mac(macOS 26.7.3, Apple 실리콘)에서 0.1.2가 열리는지는 아직 답을 못 받았다.**
- **릴리스 뒤 고친 것(아직 릴리스 안 함)**: 창 위에 끌어다 놓은 `.md`·`.txt` 파일을 탭으로 열기(`DocumentDrop`, 편집기·미리보기·시작 창). 원래 편집기에 놓으면 경로 글자가 들어가고 미리보기·시작 창은 반응이 없었다. **실제로 끌어다 놓아 보는 확인은 아직 못 했다.**
- **형제 앱**: `mac-app`이 세 앱(Epp · Gitty · Mdy) 기준으로 정리됐다(다른 세션, 2026-11-26). Mdy의 `AppAbout.swift`는 그 공통 목록이고 0.1.2에 들어 있다.
- **실제 화면 확인**: 지금까지 창 UI를 눈으로 본 적이 없다. 동작은 `Tests/harness`(편집기), 브라우저 시험(미리보기 JS·CSP), 시스템 명령으로만 확인했다.
  이 Mac 세션에는 화면 조작 도구(computer-use)가 있어서, 사용자가 허락하면 실제 창으로 확인할 수 있다.

## 남은 일

1. 다른 Mac에서 0.1.2를 Firefox로 받아 Finder로 설치 → 보통 경고 → 그래도 열기로 열리는지 사용자 확인.
2. 실제 창에서 확인 못 한 것: 툴바·사이드바·설정·시작 창 모양, 다른 앱에서 바뀐 파일 다시 불러오기, 이미지 끌어다 놓기, PDF·Word 내보내기, 프린트, Finder 훑어보기, 탭 여러 개, 창에 `.md` 끌어다 놓기.
3. README 스크린샷 `docs/images/main.png`(개인 내용이 안 보이게 사용자가 찍기), README 머리에 연결.
4. Apple 공증은 하지 않는다(가족 규칙). 첫 실행 경고는 README·릴리스 노트로 안내.
