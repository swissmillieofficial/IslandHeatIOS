import UIKit
import WebKit

final class WebViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
    private let homeURL = URL(string: "https://islandheatmusicgroup.com")!
    private let charcoal = UIColor(red: 10.0 / 255.0, green: 10.0 / 255.0, blue: 12.0 / 255.0, alpha: 1.0)
    private let ember = UIColor(red: 245.0 / 255.0, green: 130.0 / 255.0, blue: 31.0 / 255.0, alpha: 1.0)

    private var webView: WKWebView!
    private let refreshControl = UIRefreshControl()
    private let loadingOverlay = UIView()
    private let spinner = UIActivityIndicatorView(style: .large)
    private let loadingLabel = UILabel()
    private let errorOverlay = UIView()
    private let errorLabel = UILabel()
    private let retryButton = UIButton(type: .system)

    private var downloadDestinations: [ObjectIdentifier: URL] = [:]
    private var hasFinishedInitialLoad = false
    private var pendingURL: URL?

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = charcoal
        configureWebView()
        configureLoadingOverlay()
        configureErrorOverlay()
        loadHome()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        webView.frame = view.bounds
        loadingOverlay.frame = view.bounds
        errorOverlay.frame = view.bounds
    }

    func openIncomingURL(_ url: URL) {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return }
        if isViewLoaded, webView != nil {
            webView.load(URLRequest(url: url))
        } else {
            pendingURL = url
        }
    }

    // MARK: - Setup

    private func configureWebView() {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .default()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.allowsPictureInPictureMediaPlayback = true
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true

        webView = WKWebView(frame: view.bounds, configuration: configuration)
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        webView.backgroundColor = charcoal
        webView.isOpaque = false
        webView.scrollView.backgroundColor = charcoal
        webView.scrollView.contentInsetAdjustmentBehavior = .automatic
        webView.customUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(webView)

        refreshControl.tintColor = ember
        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        webView.scrollView.refreshControl = refreshControl
    }

    private func configureLoadingOverlay() {
        loadingOverlay.backgroundColor = charcoal
        loadingOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(loadingOverlay)

        spinner.color = ember
        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.startAnimating()
        loadingOverlay.addSubview(spinner)

        loadingLabel.text = "Island Heat"
        loadingLabel.textColor = UIColor(white: 1.0, alpha: 0.86)
        loadingLabel.font = UIFont.systemFont(ofSize: 18, weight: .semibold)
        loadingLabel.textAlignment = .center
        loadingLabel.translatesAutoresizingMaskIntoConstraints = false
        loadingOverlay.addSubview(loadingLabel)

        NSLayoutConstraint.activate([
            spinner.centerXAnchor.constraint(equalTo: loadingOverlay.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: loadingOverlay.centerYAnchor, constant: -12),
            loadingLabel.topAnchor.constraint(equalTo: spinner.bottomAnchor, constant: 16),
            loadingLabel.centerXAnchor.constraint(equalTo: loadingOverlay.centerXAnchor)
        ])
    }

    private func configureErrorOverlay() {
        errorOverlay.backgroundColor = charcoal
        errorOverlay.isHidden = true
        errorOverlay.alpha = 0
        errorOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(errorOverlay)

        errorLabel.text = "You're offline.\nCheck your connection and try again."
        errorLabel.textColor = UIColor(white: 1.0, alpha: 0.88)
        errorLabel.font = UIFont.systemFont(ofSize: 17, weight: .medium)
        errorLabel.textAlignment = .center
        errorLabel.numberOfLines = 0
        errorLabel.translatesAutoresizingMaskIntoConstraints = false
        errorOverlay.addSubview(errorLabel)

        retryButton.setTitle("Retry", for: .normal)
        retryButton.setTitleColor(UIColor(red: 26.0 / 255.0, green: 12.0 / 255.0, blue: 6.0 / 255.0, alpha: 1.0), for: .normal)
        retryButton.titleLabel?.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        retryButton.backgroundColor = ember
        retryButton.layer.cornerRadius = 22
        retryButton.contentEdgeInsets = UIEdgeInsets(top: 12, left: 28, bottom: 12, right: 28)
        retryButton.translatesAutoresizingMaskIntoConstraints = false
        retryButton.addTarget(self, action: #selector(handleRetry), for: .touchUpInside)
        errorOverlay.addSubview(retryButton)

        NSLayoutConstraint.activate([
            errorLabel.centerXAnchor.constraint(equalTo: errorOverlay.centerXAnchor),
            errorLabel.centerYAnchor.constraint(equalTo: errorOverlay.centerYAnchor, constant: -28),
            errorLabel.leadingAnchor.constraint(greaterThanOrEqualTo: errorOverlay.leadingAnchor, constant: 32),
            errorLabel.trailingAnchor.constraint(lessThanOrEqualTo: errorOverlay.trailingAnchor, constant: -32),
            retryButton.topAnchor.constraint(equalTo: errorLabel.bottomAnchor, constant: 22),
            retryButton.centerXAnchor.constraint(equalTo: errorOverlay.centerXAnchor),
            retryButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
        ])
    }

    private func loadHome() {
        let url = pendingURL ?? homeURL
        pendingURL = nil
        webView.load(URLRequest(url: url, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 30))
    }

    @objc private func handleRefresh() {
        hideError()
        if webView.url != nil {
            webView.reload()
        } else {
            loadHome()
        }
    }

    @objc private func handleRetry() {
        hideError()
        showLoading()
        if let url = webView.url, url.scheme == "http" || url.scheme == "https" {
            webView.reload()
        } else {
            loadHome()
        }
    }

    // MARK: - Overlays

    private func showLoading() {
        loadingOverlay.isHidden = false
        loadingOverlay.alpha = 1
        spinner.startAnimating()
        view.bringSubviewToFront(loadingOverlay)
    }

    private func hideLoading() {
        guard !loadingOverlay.isHidden else { return }
        UIView.animate(withDuration: 0.28, animations: {
            self.loadingOverlay.alpha = 0
        }, completion: { _ in
            self.loadingOverlay.isHidden = true
            self.spinner.stopAnimating()
        })
    }

    private func showError(message: String) {
        refreshControl.endRefreshing()
        hideLoading()
        errorLabel.text = message
        errorOverlay.isHidden = false
        view.bringSubviewToFront(errorOverlay)
        UIView.animate(withDuration: 0.2) {
            self.errorOverlay.alpha = 1
        }
    }

    private func hideError() {
        guard !errorOverlay.isHidden else { return }
        UIView.animate(withDuration: 0.2, animations: {
            self.errorOverlay.alpha = 0
        }, completion: { _ in
            self.errorOverlay.isHidden = true
        })
    }

    // MARK: - Host rules

    private func host(of url: URL) -> String {
        (url.host ?? "").lowercased()
    }

    private func isIslandHeat(_ url: URL) -> Bool {
        let host = host(of: url)
        return host == "islandheatmusicgroup.com" || host.hasSuffix(".islandheatmusicgroup.com")
            || host == "islandheatmusicgroup.grok.me" || host.hasSuffix(".islandheatmusicgroup.grok.me")
    }

    private func isStripe(_ url: URL) -> Bool {
        let host = host(of: url)
        return host == "stripe.com" || host.hasSuffix(".stripe.com")
    }

    private func isPaymentOrOAuth(_ url: URL) -> Bool {
        let host = host(of: url)
        let allowed = [
            "paypal.com",
            "paypalobjects.com",
            "accounts.google.com",
            "appleid.apple.com",
            "login.microsoftonline.com",
            "checkout.stripe.com",
            "js.stripe.com"
        ]
        if allowed.contains(where: { host == $0 || host.hasSuffix("." + $0) }) {
            return true
        }
        return isStripe(url)
    }

    private func isSocial(_ url: URL) -> Bool {
        let host = host(of: url)
        let social = ["instagram.com", "tiktok.com"]
        return social.contains(where: { host == $0 || host.hasSuffix("." + $0) })
    }

    private func isExternalScheme(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased() else { return false }
        return ["mailto", "tel", "sms", "facetime", "itms-apps", "itms"].contains(scheme)
    }

    private func shouldStayInApp(_ url: URL) -> Bool {
        if let scheme = url.scheme?.lowercased() {
            if scheme == "about" || scheme == "blob" || scheme == "data" { return true }
        }
        return isIslandHeat(url) || isPaymentOrOAuth(url)
    }

    private func openExternally(_ url: URL) {
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }

        if isExternalScheme(url) {
            openExternally(url)
            decisionHandler(.cancel)
            return
        }

        let mainFrame = navigationAction.targetFrame?.isMainFrame ?? true
        if isSocial(url) && (navigationAction.targetFrame == nil || mainFrame) {
            openExternally(url)
            decisionHandler(.cancel)
            return
        }

        // target=_blank / window.open
        if navigationAction.targetFrame == nil {
            if shouldStayInApp(url) {
                webView.load(navigationAction.request)
            } else if let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" {
                openExternally(url)
            }
            decisionHandler(.cancel)
            return
        }

        if let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" {
            if shouldStayInApp(url) || navigationAction.targetFrame?.isMainFrame == false {
                decisionHandler(.allow)
                return
            }
            // Main-frame navigations to unrelated sites leave the app.
            if navigationAction.navigationType == .linkActivated {
                openExternally(url)
                decisionHandler(.cancel)
                return
            }
        }

        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse, decisionHandler: @escaping @MainActor @Sendable (WKNavigationResponsePolicy) -> Void) {
        let response = navigationResponse.response
        let mime = (response.mimeType ?? "").lowercased()
        var disposition = ""
        if let http = response as? HTTPURLResponse {
            disposition = (http.value(forHTTPHeaderField: "Content-Disposition") ?? "").lowercased()
        }

        let downloadMimes: Set<String> = [
            "application/zip",
            "application/x-zip-compressed",
            "application/x-zip",
            "application/pdf",
            "application/octet-stream",
            "audio/mpeg",
            "audio/mp3",
            "audio/wav",
            "audio/x-wav",
            "audio/wave",
            "audio/aac",
            "audio/mp4",
            "audio/x-m4a",
            "audio/flac",
            "audio/ogg",
            "audio/aiff",
            "audio/x-aiff"
        ]

        let isAttachment = disposition.contains("attachment")
        if isAttachment || !navigationResponse.canShowMIMEType || (downloadMimes.contains(mime) && isAttachment) {
            decisionHandler(.download)
            return
        }

        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        download.delegate = self
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        if !hasFinishedInitialLoad {
            showLoading()
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        hasFinishedInitialLoad = true
        refreshControl.endRefreshing()
        hideError()
        hideLoading()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleNavigationFailure(error)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleNavigationFailure(error)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }

    private func handleNavigationFailure(_ error: Error) {
        let nsError = error as NSError
        // -999 cancelled, 102 frame load interrupted (typical when a navigation becomes a download).
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { 
            refreshControl.endRefreshing()
            return
        }
        if nsError.domain == "WebKitErrorDomain" && nsError.code == 102 {
            refreshControl.endRefreshing()
            hideLoading()
            return
        }

        refreshControl.endRefreshing()
        let offlineCodes: Set<Int> = [
            NSURLErrorNotConnectedToInternet,
            NSURLErrorNetworkConnectionLost,
            NSURLErrorTimedOut,
            NSURLErrorCannotFindHost,
            NSURLErrorCannotConnectToHost,
            NSURLErrorDNSLookupFailed,
            NSURLErrorInternationalRoamingOff,
            NSURLErrorDataNotAllowed
        ]
        if nsError.domain == NSURLErrorDomain && offlineCodes.contains(nsError.code) {
            showError(message: "You're offline.\nCheck your connection and try again.")
        } else {
            showError(message: "Couldn't load Island Heat.\n\(nsError.localizedDescription)")
        }
    }

    // MARK: - WKUIDelegate

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard let url = navigationAction.request.url else { return nil }
        if isExternalScheme(url) || isSocial(url) {
            openExternally(url)
            return nil
        }
        if shouldStayInApp(url) {
            webView.load(navigationAction.request)
        } else if let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" {
            openExternally(url)
        }
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable () -> Void) {
        let alert = UIAlertController(title: "Island Heat", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default, handler: { _ in
            completionHandler()
        }))
        present(alert, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable (Bool) -> Void) {
        let alert = UIAlertController(title: "Island Heat", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: { _ in
            completionHandler(false)
        }))
        alert.addAction(UIAlertAction(title: "OK", style: .default, handler: { _ in
            completionHandler(true)
        }))
        present(alert, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String, defaultText: String?, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable (String?) -> Void) {
        let alert = UIAlertController(title: "Island Heat", message: prompt, preferredStyle: .alert)
        alert.addTextField { field in
            field.text = defaultText
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: { _ in
            completionHandler(nil)
        }))
        alert.addAction(UIAlertAction(title: "OK", style: .default, handler: { _ in
            completionHandler(alert.textFields?.first?.text)
        }))
        present(alert, animated: true)
    }

    // MARK: - WKDownloadDelegate

    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String, completionHandler: @escaping @MainActor @Sendable (URL?) -> Void) {
        let safeName = sanitizedFilename(suggestedFilename.isEmpty ? (response.suggestedFilename ?? "download") : suggestedFilename)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("IslandHeatDownloads", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var destination = folder.appendingPathComponent(safeName)
        if FileManager.default.fileExists(atPath: destination.path) {
            let base = destination.deletingPathExtension().lastPathComponent
            let ext = destination.pathExtension
            let unique = "\(base)-\(Int(Date().timeIntervalSince1970))"
            destination = folder.appendingPathComponent(ext.isEmpty ? unique : "\(unique).\(ext)")
        }
        downloadDestinations[ObjectIdentifier(download)] = destination
        completionHandler(destination)
    }

    func downloadDidFinish(_ download: WKDownload) {
        let key = ObjectIdentifier(download)
        guard let fileURL = downloadDestinations.removeValue(forKey: key) else { return }
        presentShareSheet(for: fileURL)
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        downloadDestinations.removeValue(forKey: ObjectIdentifier(download))
        let alert = UIAlertController(
            title: "Download failed",
            message: error.localizedDescription,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    private func sanitizedFilename(_ name: String) -> String {
        let invalid = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        let cleaned = name.components(separatedBy: invalid).joined(separator: "-").trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? "download" : cleaned
    }

    private func presentShareSheet(for fileURL: URL) {
        let activity = UIActivityViewController(activityItems: [fileURL], applicationActivities: nil)
        if let popover = activity.popoverPresentationController {
            popover.sourceView = view
            popover.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
            popover.permittedArrowDirections = []
        }
        present(activity, animated: true)
    }
}

