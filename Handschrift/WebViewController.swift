import UIKit
import WebKit

/// Hält den Handler schwach, damit WKUserContentController keinen Retain-Zyklus erzeugt.
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}

final class WebViewController: UIViewController, WKScriptMessageHandler, WKNavigationDelegate {
    private var webView: WKWebView!
    private var store: [String: String] = [:]
    private var pendingSave: DispatchWorkItem?
    private var themeStyle: UIUserInterfaceStyle = .unspecified

    /// Liegt in "Dateien" → "Auf meinem iPad/iPhone" → "Handschrift".
    private let storeURL: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("Handschrift-Daten.json")
    }()

    // MARK: - Aufbau

    override func loadView() {
        loadStore()

        let content = WKUserContentController()
        let boot = "window.__nativeStore = \(storeJSON());"
        content.addUserScript(WKUserScript(source: boot, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        content.add(WeakMessageHandler(self), name: "native")

        let config = WKWebViewConfiguration()
        config.userContentController = content

        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = self
        web.isOpaque = false
        web.backgroundColor = .systemGroupedBackground
        web.scrollView.backgroundColor = .systemGroupedBackground
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.allowsLinkPreview = false
        webView = web
        view = web
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        applyTheme(store["hw-theme"] ?? "")

        let nc = NotificationCenter.default
        nc.addObserver(self, selector: #selector(saveNow), name: UIApplication.willResignActiveNotification, object: nil)
        nc.addObserver(self, selector: #selector(saveNow), name: UIApplication.didEnterBackgroundNotification, object: nil)
        nc.addObserver(self, selector: #selector(saveNow), name: UIApplication.willTerminateNotification, object: nil)

        if let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "web") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        view.window?.overrideUserInterfaceStyle = themeStyle
    }

    // MARK: - Speicher

    private func loadStore() {
        guard let data = try? Data(contentsOf: storeURL),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: String] else { return }
        store = obj
    }

    private func storeJSON() -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: store),
              let text = String(data: data, encoding: .utf8) else { return "{}" }
        return text
    }

    @objc private func saveNow() {
        pendingSave?.cancel()
        pendingSave = nil
        guard let data = try? JSONSerialization.data(withJSONObject: store) else { return }
        try? data.write(to: storeURL, options: .atomic)
    }

    private func scheduleSave() {
        pendingSave?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.saveNow() }
        pendingSave = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    // MARK: - Nachrichten aus der Oberfläche

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let type = body["type"] as? String else { return }
        switch type {
        case "set":
            guard let key = body["key"] as? String else { return }
            if let value = body["value"] as? String {
                store[key] = value
            } else {
                store.removeValue(forKey: key)
            }
            scheduleSave()

        case "share":
            guard let name = body["filename"] as? String,
                  let b64 = body["data"] as? String,
                  let data = Data(base64Encoded: b64) else { return }
            share(data: data, filename: name)

        case "copyImage":
            guard let b64 = body["data"] as? String, let data = Data(base64Encoded: b64) else { return }
            UIPasteboard.general.setData(data, forPasteboardType: "public.png")

        case "theme":
            applyTheme(body["value"] as? String ?? "")

        default:
            break
        }
    }

    private func share(data: Data, filename: String) {
        let safeName = filename.replacingOccurrences(of: "/", with: "-")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(safeName)
        do { try data.write(to: url, options: .atomic) } catch { return }

        let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = view
            pop.sourceRect = CGRect(x: view.bounds.midX, y: view.safeAreaInsets.top + 44, width: 1, height: 1)
            pop.permittedArrowDirections = [.up]
        }
        if let shown = presentedViewController {
            shown.dismiss(animated: false) { [weak self] in self?.present(sheet, animated: true) }
        } else {
            present(sheet, animated: true)
        }
    }

    private func applyTheme(_ theme: String) {
        switch theme {
        case "dark": themeStyle = .dark
        case "light": themeStyle = .light
        default: themeStyle = .unspecified
        }
        overrideUserInterfaceStyle = themeStyle
        view.window?.overrideUserInterfaceStyle = themeStyle
        setNeedsStatusBarAppearanceUpdate()
    }

    // MARK: - Navigation

    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let url = navigationAction.request.url, url.scheme == "http" || url.scheme == "https" {
            UIApplication.shared.open(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }
}
