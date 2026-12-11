import AppKit

extension Notification.Name {
    static let mdyScrollToAnchor = Notification.Name("MdyScrollToAnchor")
    /// 폴더 검색에서 고른 줄로 (userInfo: line, query)
    static let mdyJumpToLine = Notification.Name("MdyJumpToLine")
}

/// 문서 사이 이동: 링크 따라가기, 뒤로(⌘[)·앞으로(⌘]), 다른 문서의 #제목으로 이동
@MainActor
final class Navigator {
    static let shared = Navigator()

    private var back: [URL: [URL]] = [:]
    private var forward: [URL: [URL]] = [:]
    private var pendingAnchors: [URL: String] = [:]
    private var pendingLines: [URL: (line: Int, query: String)] = [:]

    private func key(_ url: URL) -> URL { url.standardizedFileURL }

    /// 링크를 따라 다른 문서로 갑니다. 지금 문서는 뒤로 가기 목록에 들어갑니다.
    func follow(from current: URL?, to target: URL) {
        var components = URLComponents(url: target, resolvingAgainstBaseURL: false)
        let fragment = components?.fragment
        components?.fragment = nil
        let file = key(components?.url ?? target)
        guard FileManager.default.fileExists(atPath: file.path) else {
            let alert = NSAlert()
            alert.messageText = tr("문서를 찾을 수 없어요")
            alert.informativeText = file.path
            alert.runModal()
            return
        }
        if let current, key(current) != file {
            back[file] = (back[key(current)] ?? []) + [key(current)]
            forward[file] = []
        }
        open(file, anchor: fragment)
    }

    func canGoBack(from current: URL?) -> Bool { current.map { !(back[key($0)] ?? []).isEmpty } ?? false }
    func canGoForward(from current: URL?) -> Bool { current.map { !(forward[key($0)] ?? []).isEmpty } ?? false }

    func goBack(from current: URL?) {
        guard let current = current.map(key), var stack = back[current], let previous = stack.popLast() else { NSSound.beep(); return }
        back[previous] = stack
        forward[previous] = [current] + (forward[current] ?? [])
        open(previous, anchor: nil)
    }

    func goForward(from current: URL?) {
        guard let current = current.map(key), var stack = forward[current], !stack.isEmpty else { NSSound.beep(); return }
        let next = stack.removeFirst()
        back[next] = (back[current] ?? []) + [current]
        forward[next] = stack
        open(next, anchor: nil)
    }

    /// 문서를 엽니다. 이미 열려 있으면 그 창(탭)을 앞으로 가져옵니다.
    func open(_ url: URL, anchor: String? = nil, line: Int? = nil, query: String = "") {
        if let anchor, !anchor.isEmpty { pendingAnchors[key(url)] = anchor }
        if let line { pendingLines[key(url)] = (line, query) }
        NSDocumentController.shared.openDocument(withContentsOf: url, display: true) { [weak self] _, alreadyOpen, error in
            Task { @MainActor in
                if let error { NSAlert(error: error).runModal(); return }
                // 이미 열려 있던 문서는 창이 새로 뜨지 않으므로 직접 알려 줍니다.
                if alreadyOpen, let anchor = self?.takeAnchor(for: url) {
                    NotificationCenter.default.post(name: .mdyScrollToAnchor, object: url.standardizedFileURL, userInfo: ["id": anchor])
                }
                if alreadyOpen, let target = self?.takeLine(for: url) {
                    NotificationCenter.default.post(name: .mdyJumpToLine, object: url.standardizedFileURL,
                                                    userInfo: ["line": target.line, "query": target.query])
                }
            }
        }
    }

    func takeAnchor(for url: URL) -> String? {
        pendingAnchors.removeValue(forKey: key(url))
    }

    func takeLine(for url: URL) -> (line: Int, query: String)? {
        pendingLines.removeValue(forKey: key(url))
    }
}

/// 창 위에 끌어다 놓은 문서 파일(.md·.txt)을 탭으로 엽니다.
/// 이미지 같은 다른 파일은 여기서 다루지 않고 편집기의 끌어놓기(이미지 넣기)로 넘깁니다.
@MainActor
enum DocumentDrop {
    nonisolated static let extensions: Set<String> = PreviewController.markdownExtensions.union(["txt", "text", "srt", "vtt"])

    static func documents(in pasteboard: NSPasteboard) -> [URL] {
        let urls = (pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]) ?? []
        return urls.filter { extensions.contains($0.pathExtension.lowercased()) }
    }

    /// 놓은 파일이 모두 문서면 열고 true. 문서가 아닌 파일이 섞여 있으면 아무것도 하지 않고 false.
    static func open(from pasteboard: NSPasteboard) -> Bool {
        let all = (pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]) ?? []
        let docs = all.filter { extensions.contains($0.pathExtension.lowercased()) }
        guard !docs.isEmpty, docs.count == all.count else { return false }
        for url in docs { Navigator.shared.open(url) }
        return true
    }
}
