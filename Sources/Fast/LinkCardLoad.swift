import AppKit
import ImageIO
import WebKit

/// One warm page, in the source's cookie store. It is not in the browser's
/// tabs, history or session until a click actually opens it. Dialogs,
/// downloads, popups and capture requests from a hover are never offered.
@MainActor
final class LinkCardLoad: NSObject, WKNavigationDelegate, WKUIDelegate {
    let page: Tab
    let url: URL
    fileprivate(set) var finished = false
    fileprivate(set) var failed = false
    private var handedOver = false
    /// Set when Chromium draws the page: it hears its engine's events here.

    init(url: URL, source: Tab) {
        self.url = url
        let config = Web.configuration(shy: source.shy, store: source.store)
        config.mediaTypesRequiringUserActionForPlayback = .all
        page = Tab(shy: source.shy, configuration: config, factory: .webKitOnly)
        super.init()
        page.from = source.id
        page.delegate = self
        page.page.frame = CGRect(x: 0, y: 0, width: 1000, height: 720)
        page.go(to: url)
    }

    func cancel() {
        guard !handedOver else { return }
        page.close()
    }

    func take() -> Tab? {
        guard !failed, !handedOver else { return nil }
        handedOver = true
        page.delegate = nil
        return page
    }

    func read() async throws -> LinkSummary.Page {
        // Wait for a committed document, then read its rendered DOM, which
        // includes descriptions and text supplied by a site's own scripts.
        // A short link's page (t.co) finishes, then sends itself on by
        // script or a refresh: settled is finished with nothing loading
        // after a moment, so its few words are never the card's.
        var settled = 0
        for _ in 0..<100 {
            try Task.checkCancellation()
            if failed { throw URLError(.cannotLoadFromNetwork) }
            settled = finished && !page.page.isLoading ? settled + 1 : 0
            if settled >= 3 { break }
            try await Task.sleep(for: .milliseconds(120))
        }
        guard finished, !failed else { throw URLError(.timedOut) }
        // PageView's callback overload intentionally shadows WKWebView's
        // async convenience overload. Bridge its Result explicitly.
        let html: String = try await withCheckedThrowingContinuation { done in
            page.page.run("document.documentElement.outerHTML.slice(0,600000)", in: .yab) { result in
                switch result {
                case .success(let value): done.resume(returning: value as? String ?? "")
                case .failure(let error): done.resume(throwing: error)
                }
            }
        }
        try Task.checkCancellation()
        return LinkSummary.read(html)
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(action.request.url.map(LinkCardRules.web) == true ? .allow : .cancel)
    }

    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse,
                 decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
        guard response.isForMainFrame else {
            decisionHandler(response.canShowMIMEType ? .allow : .cancel)
            return
        }
        if let http = response.response as? HTTPURLResponse, http.statusCode >= 400 { failed = true }
        if !response.canShowMIMEType { failed = true }
        decisionHandler(failed ? .cancel : .allow)
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) { finished = false }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { finished = true }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code != NSURLErrorCancelled { failed = true }
    }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if (error as NSError).code != NSURLErrorCancelled { failed = true }
    }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { failed = true }
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? { nil }
    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) { completionHandler() }
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) { completionHandler(false) }
    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                 defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping (String?) -> Void) { completionHandler(nil) }
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                 decisionHandler: @escaping (WKPermissionDecision) -> Void) { decisionHandler(.deny) }

    /// Decode only a small thumbnail; an og:image can be many megapixels.
    static func image(_ address: String, relativeTo url: URL, store: WKWebsiteDataStore) async -> NSImage? {
        guard !address.isEmpty, let target = URL(string: address, relativeTo: url)?.absoluteURL,
              LinkCardRules.web(target), !Task.isCancelled,
              let answer = try? await LiveReader.get(target, accept: "image/*", store: store),
              answer.status == 200, answer.data.count <= 2_000_000, !Task.isCancelled,
              let source = CGImageSourceCreateWithData(answer.data as CFData, nil),
              let picture = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: 640,
                kCGImageSourceCreateThumbnailWithTransform: true,
              ] as CFDictionary) else { return nil }
        return NSImage(cgImage: picture, size: CGSize(width: CGFloat(picture.width), height: CGFloat(picture.height)))
    }
}
