import SwiftUI
import WebKit
import UIKit

/// iPad-only host for Backspace's existing web client.
/// The React interface remains the UI; SwiftUI only provides the full-screen web surface
/// and a one-time instance-address setup screen.
struct InstanceView: View {
    @AppStorage("backspace.instanceURL") private var savedURL = ""
    @State private var address = ""
    @State private var activeURL: URL?

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color(red: 11 / 255, green: 11 / 255, blue: 16 / 255)
                    .ignoresSafeArea()

                if let activeURL {
                    BackspaceWebView(url: activeURL)
                        .frame(
                            width: geometry.size.width,
                            height: geometry.size.height
                        )
                        .position(
                            x: geometry.size.width / 2,
                            y: geometry.size.height / 2
                        )
                } else {
                    setup
                        .frame(
                            width: geometry.size.width,
                            height: geometry.size.height
                        )
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .ignoresSafeArea()
        .background(Color.black.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .onAppear {
            address = savedURL
            activeURL = Self.validURL(savedURL)
        }
    }

    private var setup: some View {
        VStack(alignment: .leading, spacing: 22) {
            Spacer(minLength: 0)

            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 48, weight: .medium))
                .foregroundStyle(Color(red: 0.58, green: 0.49, blue: 1.0))

            VStack(alignment: .leading, spacing: 8) {
                Text("Connect to Backspace")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text("Enter your Backspace instance address. The original web client will fill the iPad display.")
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
                    .background(
                        Color(red: 0.42, green: 0.34, blue: 0.9),
                        in: RoundedRectangle(cornerRadius: 13)
                    )
                }
                .disabled(Self.validURL(address) == nil)
                .opacity(Self.validURL(address) == nil ? 0.45 : 1)
            }

            Spacer(minLength: 0)

            Text("An existing Backspace server is required. This app does not host a server.")
                .font(.footnote)
                .foregroundStyle(.tertiary)
        }
        .padding(28)
        .frame(maxWidth: 620)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.055, green: 0.055, blue: 0.075))
    }

    private func connect() {
        guard let url = Self.validURL(address) else { return }
        savedURL = url.absoluteString
        activeURL = url
    }

    private static func validURL(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, var components = URLComponents(string: trimmed) else {
            return nil
        }

        if components.scheme == nil {
            components.scheme = "https"
        }

        guard
            components.scheme == "https" || components.scheme == "http",
            let host = components.host,
            host.contains(".") || host == "localhost",
            let url = components.url
        else {
            return nil
        }

        return url
    }
}

private struct BackspaceWebView: UIViewRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator

        // Keep the web page flush with the app's actual iPad window bounds.
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 11 / 255, green: 11 / 255, blue: 16 / 255, alpha: 1)
        webView.scrollView.backgroundColor = webView.backgroundColor
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.contentInset = .zero
        webView.scrollView.scrollIndicatorInsets = .zero
        webView.allowsBackForwardNavigationGestures = true

        webView.load(URLRequest(
            url: url,
            cachePolicy: .useProtocolCachePolicy,
            timeoutInterval: 30
        ))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard webView.url?.absoluteString != url.absoluteString else { return }
        webView.load(URLRequest(
            url: url,
            cachePolicy: .useProtocolCachePolicy,
            timeoutInterval: 30
        ))
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        func webView(
            _ webView: WKWebView,
            requestMediaCapturePermissionFor origin: WKSecurityOrigin,
            initiatedByFrame frame: WKFrameInfo,
            type: WKMediaCaptureType,
            decisionHandler: @escaping (WKPermissionDecision) -> Void
        ) {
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
            guard
                navigationAction.targetFrame == nil,
                let url = navigationAction.request.url,
                url.scheme == "https" || url.scheme == "http"
            else {
                return nil
            }

            webView.load(URLRequest(url: url))
            return nil
        }
    }
}
