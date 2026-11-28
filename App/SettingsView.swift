import CellarKit
import SwiftUI

/// Server status, admin unlock, CellarTracker sync and collection info.
struct SettingsView: View {
    @Environment(CollectionModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var passcode = ""
    @State private var unlockError: String?
    @State private var isUnlocking = false
    @State private var username = ""
    @State private var password = ""
    @State private var confirmingSignOut = false
    @State private var uploadMessage: String?
    @State private var isUploading = false

    var body: some View {
        NavigationStack {
            Form {
                menuSection
                adminSection
                // Admin-only controls are always listed, and greyed out
                // until admin mode is unlocked.
                Group {
                    cellarTrackerSection
                    if !model.localEdits.isEmpty { localEditsSection }
                }
                .disabled(!model.isAdmin)
                collectionSection
            }
            .navigationTitle("Settings")
            .onAppear { model.isSettingsOpen = true }
            .onDisappear { model.isSettingsOpen = false }
            .sheet(item: Binding(
                get: { model.syncReport },
                set: { model.syncReport = $0 }
            )) { report in
                SyncReportView(report: report)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    // MARK: Sections

    private var menuSection: some View {
        Section {
            LabeledContent("Server", value: model.isServerConfigured ? "Connected" : "Not set up in this build")
            LabeledContent("Collection synced") {
                Text(model.lastSynced.map { $0.formatted(.relative(presentation: .named)) } ?? "Not yet")
            }
            ActionButton(
                model.isAdmin ? "Sync from CellarTracker and server" : "Sync from server",
                systemImage: "arrow.triangle.2.circlepath",
                isBusy: model.isBusy
            ) {
                Task { await model.sync() }
            }
            .disabled(!model.isServerConfigured || model.isBusy)
            if let error = model.syncError {
                Text(error).foregroundStyle(.red)
            }
        } header: {
            Text("Menu")
        } footer: {
            Text(model.isAdmin
                ? "Downloads the collection from CellarTracker and updates every iPad and the web page."
                : "Gets the latest collection and edits from the cabinet server. The app also checks whenever it opens.")
        }
    }

    private var adminSection: some View {
        Section {
            if model.isAdmin {
                LabeledContent("Admin mode", value: "On")
                ActionButton("Lock admin mode", systemImage: "lock", prominent: false) { model.lockAdmin() }
            } else {
                SecureField("Admin passcode", text: $passcode)
                    .textContentType(.password)
                    .onSubmit(unlock)
                ActionButton("Unlock admin mode", systemImage: "lock.open", isBusy: isUnlocking, action: unlock)
                    .disabled(passcode.isEmpty || isUnlocking)
                if let unlockError {
                    Text(unlockError).foregroundStyle(.red)
                }
            }
        } header: {
            Text("Admin")
        } footer: {
            Text("Admin mode lets you sync from CellarTracker, edit bottles and see hidden ones. It locks again when the app is closed.")
        }
    }

    private var cellarTrackerSection: some View {
        Section {
            if model.hasCredentials {
                LabeledContent("Login", value: "Saved on this iPad")
                ActionButton("Forget CellarTracker login", systemImage: "trash", prominent: false, role: .destructive) {
                    confirmingSignOut = true
                }
                    .confirmationDialog(
                        "Forget the CellarTracker login on this iPad?",
                        isPresented: $confirmingSignOut,
                        titleVisibility: .visible
                    ) {
                        Button("Forget login", role: .destructive) { model.signOut() }
                    } message: {
                        Text("The menu stays as it is. You'll need the login again to sync from this iPad.")
                    }
            } else {
                TextField("Username", text: $username)
                    .textContentType(.username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                SecureField("Password", text: $password)
                    .textContentType(.password)
                    .onSubmit(signIn)
                ActionButton("Sign in and sync", systemImage: "person.badge.key", isBusy: model.isSyncing, action: signIn)
                    .disabled(username.isEmpty || password.isEmpty || model.isSyncing)
            }
        } header: {
            Text("CellarTracker")
        } footer: {
            Text((model.isAdmin ? "" : "Unlock admin mode to use these. ")
                + "The login is saved only on this iPad, in the Keychain. For each sync it's passed to the cabinet server, used once to download the collection, and not stored there.")
        }
    }

    private var localEditsSection: some View {
        Section {
            ActionButton(
                model.localEdits.count == 1 ? "Upload 1 edit" : "Upload \(model.localEdits.count) edits",
                systemImage: "icloud.and.arrow.up",
                isBusy: isUploading,
                action: uploadEdits
            )
            .disabled(isUploading)
            if let uploadMessage {
                Text(uploadMessage).foregroundStyle(.secondary)
            }
        } header: {
            Text("Edits saved on this iPad")
        } footer: {
            Text("Edits made before the menu was shared are only on this iPad. Upload them once so every iPad gets them.")
        }
    }

    private var collectionSection: some View {
        Section("Collection") {
            LabeledContent("Showing", value: model.isSampleData ? "Sample data" : "CellarTracker")
            LabeledContent("Bottles", value: "\(model.totalBottles)")
            LabeledContent("Products", value: "\(model.productCount)")
            if !model.unmappedLocations.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Locations not assigned to a house")
                        .foregroundStyle(.orange)
                    Text(model.unmappedLocations.joined(separator: ", "))
                        .font(.footnote)
                    Text("Bottles here only show under \"Both houses\".")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: Actions

    private func unlock() {
        guard !passcode.isEmpty else { return }
        isUnlocking = true
        unlockError = nil
        Task {
            unlockError = await model.unlockAdmin(passcode: passcode)
            isUnlocking = false
            if unlockError == nil { passcode = "" }
        }
    }

    private func signIn() {
        let credentials = CellarTrackerCredentials(
            username: username.trimmingCharacters(in: .whitespaces),
            password: password
        )
        Task {
            if await model.signIn(credentials) {
                password = ""
            }
        }
    }

    private func uploadEdits() {
        isUploading = true
        uploadMessage = nil
        Task {
            do {
                let count = try await model.uploadLocalEdits()
                uploadMessage = count == 1 ? "Uploaded 1 edit." : "Uploaded \(count) edits."
            } catch {
                uploadMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            }
            isUploading = false
        }
    }
}

/// A clearly button-shaped action for Settings rows: filled for the main
/// action, outlined otherwise, with a spinner while it runs. Greys out when
/// disabled (e.g. admin actions outside admin mode).
private struct ActionButton: View {
    let title: String
    var systemImage: String?
    var prominent = true
    var role: ButtonRole?
    var isBusy = false
    let action: () -> Void

    init(
        _ title: String,
        systemImage: String? = nil,
        prominent: Bool = true,
        role: ButtonRole? = nil,
        isBusy: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.prominent = prominent
        self.role = role
        self.isBusy = isBusy
        self.action = action
    }

    var body: some View {
        let button = Button(role: role, action: action) {
            HStack(spacing: 8) {
                if isBusy {
                    ProgressView().controlSize(.small)
                } else if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title).fontWeight(prominent ? .semibold : .regular)
            }
            .padding(.horizontal, 4)
        }
        .controlSize(.large)
        .tint(role == .destructive ? .red : Theme.accent)
        .padding(.vertical, 2)

        if prominent {
            button.buttonStyle(.borderedProminent)
        } else {
            button.buttonStyle(.bordered)
        }
    }
}

