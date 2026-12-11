import Foundation
import UniformTypeIdentifiers
import WebKit

/// 미리보기가 문서 폴더의 그림을 보여 주게 하는 주소 처리기.
///
/// `loadHTMLString(baseURL: 문서 폴더)`로는 WebKit이 그 폴더의 파일을 읽지 못해서 `![](그림.png)` 같은
/// 상대 경로 그림이 깨졌어요(macOS 26에서 확인). 그래서 미리보기 페이지의 기준 주소를
/// `mdy-file://local/<문서 폴더>/`로 두고, 여기서 그림·소리·영상 파일만 읽어서 내줘요.
/// 마크다운 원문의 주소(`src="그림.png"`)는 그대로라 HTML·Word 내보내기와 복사는 바뀌지 않아요.
@MainActor
final class LocalFileScheme: NSObject, WKURLSchemeHandler {
    nonisolated static let scheme = "mdy-file"
    private nonisolated static let host = "local"

    /// 내주는 파일 종류. 문서·실행 파일 같은 다른 파일은 미리보기가 읽을 수 없어요.
    nonisolated static let allowedExtensions: Set<String> = [
        "png", "jpg", "jpeg", "gif", "webp", "svg", "bmp", "tif", "tiff", "heic", "heif", "ico", "avif",
        "mp4", "m4v", "mov", "webm", "mp3", "m4a", "wav", "aac", "ogg",
    ]

    /// 문서 폴더 → 미리보기 페이지의 기준 주소 (`mdy-file://local/<폴더>/`)
    /// `generation`: 새로 고침(F5)마다 올려요. 호스트가 `local2`처럼 바뀌어 그림 주소가 모두 새것이 되므로
    /// WebKit 이 기억해 둔 옛 그림 대신 파일을 다시 읽어요.
    nonisolated static func baseURL(for directory: URL, generation: Int = 0) -> URL? {
        var components = URLComponents()
        components.scheme = scheme
        components.host = generation > 0 ? host + String(generation) : host
        let path = directory.standardizedFileURL.path
        components.path = path.hasSuffix("/") ? path : path + "/"
        return components.url
    }

    /// 미리보기 안의 `mdy-file://` 주소 → 실제 파일 주소(#위치는 그대로). 다른 주소는 nil.
    nonisolated static func fileURL(from url: URL) -> URL? {
        guard url.scheme == scheme, let h = url.host, h == host || (h.hasPrefix(host) && Int(h.dropFirst(host.count)) != nil)
        else { return nil }
        let file = URL(fileURLWithPath: url.path)
        guard let fragment = url.fragment(percentEncoded: true), !fragment.isEmpty,
              var components = URLComponents(url: file, resolvingAgainstBaseURL: false) else { return file }
        components.percentEncodedFragment = fragment
        return components.url ?? file
    }

    private var stopped = Set<ObjectIdentifier>()

    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        let id = ObjectIdentifier(task)
        guard let url = task.request.url, let file = Self.fileURL(from: url),
              Self.allowedExtensions.contains(file.pathExtension.lowercased()) else {
            task.didFailWithError(URLError(.noPermissionsToReadFile))
            return
        }
        // 큰 그림도 화면이 멈추지 않게 읽기는 뒤에서 해요. task 는 다시 메인에서만 써요.
        nonisolated(unsafe) let task = task
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let data = try? Data(contentsOf: file, options: .mappedIfSafe)
            DispatchQueue.main.async { [weak self] in
                guard let self, self.stopped.remove(id) == nil else { return }
                guard let data else {
                    task.didFailWithError(URLError(.fileDoesNotExist))
                    return
                }
                let mime = UTType(filenameExtension: file.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
                task.didReceive(URLResponse(url: url, mimeType: mime, expectedContentLength: data.count, textEncodingName: nil))
                task.didReceive(data)
                task.didFinish()
            }
        }
    }

    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {
        stopped.insert(ObjectIdentifier(task))
    }
}
