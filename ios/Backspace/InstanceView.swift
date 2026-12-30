import SwiftUI

struct ClientRootView: View {
    @AppStorage("backspace.server") private var server = ""
    @AppStorage("backspace.token") private var token = ""
    @AppStorage("backspace.username") private var username = ""
    @State private var api: BackspaceAPI?

    var body: some View {
        Group {
            if let api {
                BackspaceWorkspace(api: api, username: username) {
                    token = ""
                    self.api = nil
                }
            } else {
                LoginScreen(server: $server, token: $token, username: $username) { connectedAPI in
                    api = connectedAPI
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.043, green: 0.043, blue: 0.063))
        .task {
            guard !token.isEmpty, let saved = try? BackspaceAPI(address: server, token: token) else { return }
            api = saved
        }
    }
}

private struct LoginScreen: View {
    @Binding var server: String
    @Binding var token: String
    @Binding var username: String
    let onConnect: (BackspaceAPI) -> Void
    @State private var password = ""
    @State private var busy = false
    @State private var error = ""

    var body: some View {
        VStack(spacing: 0) {
            Spacer()
            VStack(alignment: .leading, spacing: 26) {
                HStack(spacing: 13) {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.system(size: 35, weight: .semibold))
                        .foregroundStyle(Color(red: 0.68, green: 0.62, blue: 1))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("BACKSPACE").font(.caption.weight(.bold)).tracking(2.4).foregroundStyle(.secondary)
                        Text("Welcome back").font(.system(size: 30, weight: .bold, design: .rounded))
                    }
                }
                VStack(spacing: 13) {
                    field("SERVER ADDRESS", placeholder: "https://chat.example.com", text: $server, secure: false)
                    field("USERNAME", placeholder: "Your username", text: $username, secure: false)
                    field("PASSWORD", placeholder: "Your password", text: $password, secure: true)
                }
                if !error.isEmpty {
                    Text(error).font(.footnote).foregroundStyle(.red).frame(maxWidth: .infinity, alignment: .leading)
                }
                Button {
                    Task { await signIn() }
                } label: {
                    HStack {
                        if busy { ProgressView().tint(.white) }
                        Text(busy ? "Connecting…" : "Connect")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(.headline)
                    .padding(17)
                    .background(Color(red: 0.43, green: 0.36, blue: 0.92), in: RoundedRectangle(cornerRadius: 15))
                }
                .disabled(busy || server.isEmpty || username.isEmpty || password.isEmpty)
                Text("Connect to your own Backspace instance.")
                    .font(.footnote).foregroundStyle(.tertiary)
            }
            .padding(34)
            .frame(maxWidth: 520)
            .background(Color.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 25))
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(30)
    }

    @ViewBuilder private func field(_ title: String, placeholder: String, text: Binding<String>, secure: Bool) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.caption.weight(.bold)).tracking(1.1).foregroundStyle(.secondary)
            Group {
                if secure {
                    SecureField(placeholder, text: text)
                } else {
                    TextField(placeholder, text: text)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .keyboardType(title == "SERVER ADDRESS" ? .URL : .default)
                }
            }
            .padding(15)
            .background(Color.black.opacity(0.22), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.07)))
        }
    }

    private func signIn() async {
        busy = true
        error = ""
        defer { busy = false }
        do {
            let client = try BackspaceAPI(address: server)
            let auth = try await client.login(username: username, password: password)
            token = auth.token
            self.username = auth.user.username
            let authenticated = try BackspaceAPI(address: server, token: auth.token)
            onConnect(authenticated)
        } catch {
            self.error = error.localizedDescription
        }
    }
}

private struct BackspaceWorkspace: View {
    let api: BackspaceAPI
    let username: String
    let onLogout: () -> Void
    @State private var spaces: [BackspaceSpace] = []
    @State private var selectedSpace: BackspaceSpace?
    @State private var channels: [BackspaceChannel] = []
    @State private var selectedChannel: BackspaceChannel?
    @State private var messages: [BackspaceMessage] = []
    @State private var loading = false
    @State private var error = ""

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 12) {
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.title2).foregroundStyle(.purple).padding(.bottom, 8)
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(spaces) { space in
                            Button { Task { await select(space) } } label: {
                                Text(String(space.name.prefix(1)).uppercased())
                                    .font(.headline)
                                    .frame(width: 48, height: 48)
                                    .background(selectedSpace?.id == space.id ? Color.purple.opacity(0.65) : Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 15))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Spacer()
                Button(action: onLogout) { Image(systemName: "rectangle.portrait.and.arrow.right").font(.title3) }
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 12)
            .frame(width: 76)
            .background(Color.black.opacity(0.22))

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(selectedSpace?.name ?? "Your spaces").font(.title3.bold())
                    Spacer()
                    Text("@\(username)").font(.caption).foregroundStyle(.secondary)
                }
                .padding(20)
                Divider().overlay(Color.white.opacity(0.06))
                ScrollView {
                    VStack(alignment: .leading, spacing: 7) {
                        ForEach(channels) { channel in
                            Button { Task { await select(channel) } } label: {
                                HStack(spacing: 9) {
                                    Image(systemName: channel.type == "voice" ? "speaker.wave.2" : "number")
                                    Text(channel.name)
                                    Spacer()
                                }
                                .font(.system(size: 15, weight: selectedChannel?.id == channel.id ? .semibold : .regular))
                                .foregroundStyle(selectedChannel?.id == channel.id ? .white : .secondary)
                                .padding(12)
                                .background(selectedChannel?.id == channel.id ? Color.white.opacity(0.09) : .clear, in: RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(12)
                }
            }
            .frame(width: 245)
            .background(Color(red: 0.065, green: 0.065, blue: 0.09))

            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(selectedChannel.map { "# " + $0.name } ?? "Choose a channel").font(.title3.bold())
                        if let topic = selectedChannel?.topic, !topic.isEmpty {
                            Text(topic).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                    Spacer()
                    if loading { ProgressView() }
                }
                .padding(20)
                Divider().overlay(Color.white.opacity(0.06))
                if let selectedChannel {
                    MessagePane(api: api, channel: selectedChannel, messages: $messages, error: $error)
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "bubble.left.and.bubble.right")
                            .font(.system(size: 42))
                            .foregroundStyle(.secondary)
                        Text("Welcome to Backspace").font(.title2.bold())
                        Text("Choose a space and channel to open a conversation.")
                            .font(.body).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(red: 0.043, green: 0.043, blue: 0.063))
        }
        .task { await loadSpaces() }
    }

    private func loadSpaces() async {
        do { spaces = try await api.spaces() }
        catch let failure { self.error = failure.localizedDescription }
    }

    private func select(_ space: BackspaceSpace) async {
        selectedSpace = space
        selectedChannel = nil
        messages = []
        do {
            let detail = try await api.space(space.id)
            channels = detail.channels.filter { $0.type == "text" }.sorted { $0.name < $1.name }
            if let first = channels.first { await select(first) }
        } catch let failure { self.error = failure.localizedDescription }
    }

    private func select(_ channel: BackspaceChannel) async {
        selectedChannel = channel
        loading = true
        defer { loading = false }
        do { messages = try await api.messages(channelID: channel.id) }
        catch let failure { error = failure.localizedDescription }
    }
}

private struct MessagePane: View {
    let api: BackspaceAPI
    let channel: BackspaceChannel
    @Binding var messages: [BackspaceMessage]
    @Binding var error: String
    @State private var draft = ""
    @State private var sending = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        ForEach(messages) { message in
                            HStack(alignment: .top, spacing: 12) {
                                Circle().fill(Color.purple.opacity(0.55)).frame(width: 36, height: 36)
                                    .overlay(Text(String((message.user.displayName ?? message.user.username).prefix(1)).uppercased()).font(.caption.bold()))
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(message.user.displayName ?? message.user.username).font(.subheadline.bold())
                                        Text(Date(timeIntervalSince1970: message.createdAt / 1000), style: .time).font(.caption2).foregroundStyle(.tertiary)
                                    }
                                    Text(message.content ?? "").font(.body).textSelection(.enabled)
                                }
                                Spacer(minLength: 0)
                            }
                            .id(message.id)
                        }
                    }
                    .padding(22)
                }
                .onChange(of: messages.count) { _ in
                    if let last = messages.last { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
            if !error.isEmpty {
                Text(error).font(.caption).foregroundStyle(.red).padding(.horizontal, 12)
            }
            HStack(spacing: 12) {
                TextField("Message #\(channel.name)", text: $draft, axis: .vertical)
                    .lineLimit(1...5)
                    .padding(13)
                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 13))
                Button {
                    Task { await send() }
                } label: {
                    Image(systemName: "arrow.up").font(.headline)
                        .frame(width: 44, height: 44)
                        .background(Color.purple, in: RoundedRectangle(cornerRadius: 13))
                }
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || sending)
            }
            .padding(16)
        }
    }

    private func send() async {
        let content = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else { return }
        sending = true
        defer { sending = false }
        do {
            let message = try await api.sendMessage(channelID: channel.id, content: content)
            messages.append(message)
            draft = ""
        } catch { error = error.localizedDescription }
    }
}
