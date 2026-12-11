import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static let markdown = UTType(importedAs: "net.daringfireball.markdown", conformingTo: .plainText)
    /// .srt 자막. macOS 에 정해진 종류가 없어서 Info.plist 에서 일반 텍스트로 선언해요.
    static let subrip = UTType(importedAs: "com.eddieee.mdy.subrip", conformingTo: .plainText)
    /// .vtt 자막 (macOS 가 아는 종류지만 일반 텍스트로 치지 않아서 따로 적어요)
    static let webVTT = UTType("org.w3.webvtt") ?? UTType(importedAs: "org.w3.webvtt", conformingTo: .plainText)

    /// 자막 파일 종류. 다른 앱이 .srt 를 다른 이름으로 선언했을 수도 있어서, 확장자로 찾은 종류도 함께 넣어요.
    static var subtitles: [UTType] {
        var types: [UTType] = [.subrip, .webVTT]
        for ext in ["srt", "vtt"] {
            if let t = UTType(filenameExtension: ext), !types.contains(t) { types.append(t) }
        }
        return types
    }
}

struct MarkdownDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.markdown, .plainText] + UTType.subtitles }
    static var writableContentTypes: [UTType] { [.markdown, .plainText] + UTType.subtitles }

    var text: String

    init(text: String = "") {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        text = Self.decode(data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }

    /// UTF-8 우선, BOM 이 있는 UTF-16, 한글 레거시 인코딩(CP949) 순으로 시도합니다.
    static func decode(_ data: Data) -> String {
        if let s = String(data: data, encoding: .utf8) {
            return s.hasPrefix("\u{FEFF}") ? String(s.dropFirst()) : s
        }
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]),
           let s = String(data: data, encoding: .utf16) {
            return s
        }
        let cp949 = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(
            CFStringEncoding(CFStringEncodings.dosKorean.rawValue)))
        if let s = String(data: data, encoding: cp949) { return s }
        return String(decoding: data, as: UTF8.self)
    }
}
