import SwiftUI
import WebKit
import UIKit

struct InstanceView: View {
    @AppStorage("backspace.instanceURL") private var savedURL = ""
    @State private var address = ""
    @State private var activeURL: URL?

    var body: some View {
        Group {
            if let activeURL {
                BackspaceWebView(url: activeURL)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .ignoresSafeArea()
            } else {
                setup
            }
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
        .onAppear {
            address = savedURL
            if let url = Self.validURL(savedURL) {
                activeURL = url
            }
        }
    }

    // This is only the first-run instance selector. Once connected, the app
    // displays the instance's unmodified Backspace web client edge-to-edge.
    private var setup: some View {
        VStack(alignment: .leading, spacing: 22) {
            Spacer()
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 54, weight: .medium))
                .foregroundStyle(Color(red: 0.58, green: 0.49, blue: 1.0))
            VStack(alignment: .leading, spacing: 8) {
                Text("Connect to Backspace")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text("Enter the address of your Backspace instance. The app will open its original web client.")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("INSTANCE URL")
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(.secondary)
                TextField("https://chat.example.com", text: $address)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.URL)
                    .autocorrectionDisabled()
                    .padding(15)
                    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 13))
                    .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color.white.opacity(0.1)))
                Button(action: connect) {
                    HStack {
                        Text("Connect")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(.headline)
                    .padding(16)
                    .foregroundStyle(.white)
                    .background(Color(red: 0.42, green: 0.34, blue: 0.9), in: RoundedRectangle(cornerRadius: 13))
                }
                .disabled(Self.validURL(address) == nil)
                .opacity(Self.validURL(address) == nil ? 0.45 : 1)
            }
            Spacer()
            Text("You need an existing Backspace instance. This app does not host a server.")
                .font(.footnote)
                .foregroundStyle(.tertiary)
        }
        .padding(26)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.055, green: 0.055, blue: 0.075))
    }

    private func connect() {
        guard let url = Self.validURL(address) else { return }
        let normalized = url.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        savedURL = normalized
        activeURL = URL(string: normalized)
    }

    private static func validURL(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, var components = URLComponents(string: trimmed) else { return nil }
        if components.scheme == nil { components.scheme = "https" }
        guard components.scheme == "https" || components.scheme == "http",
              let host = components.host,
              host.contains(".") || host == "localhost",
              let url = components.url else { return nil }
        return url
    }
}

private struct BackspaceWebView: UIViewRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.preferences.javaScriptCanOpenWindowsAutomatically = false

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = true
        webView.load(URLRequest(url: url, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 30))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard webView.url?.absoluteString != url.absoluteString else { return }
        webView.load(URLRequest(url: url, cachePolicy: .useProtocolCachePolicy, timeoutInterval: 30))
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        func webView(
            _ webView: WKWebView,
            requestMediaCapturePermissionFor origin: WKSecurityOrigin,
            initiatedByFrame frame: WKFrameInfo,
            type: WKMediaCaptureType,
            decisionHandler: @escaping (WKPermissionDecision) -> Void
        ) {
            // WebKit presents the normal iOS camera/microphone permission prompt.
            decisionHandler(.prompt)
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            guard let url = navigationAction.request.url else {
                decisionHandler(.cancel)
                return
            }
            if url.scheme == "https" || url.scheme == "http" {
                decisionHandler(.allow)
            } else {
                decisionHandler(.cancel)
                UIApplication.shared.open(url)
            }
        }

        func webView(
            _ webView: WKWebView,
            createWebViewWith configuration: WKWebViewConfiguration,
            for navigationAction: WKNavigationAction,
            windowFeatures: WKWindowFeatures
        ) -> WKWebView? {
            guard navigationAction.targetFrame == nil,
                  let url = navigationAction.request.url,
                  url.scheme == "https" || url.scheme == "http" else { return nil }
            webView.load(URLRequest(url: url))
            return nil
        }
    }
}
