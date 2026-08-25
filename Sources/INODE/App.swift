import SwiftUI
import AppKit
import CleanCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ n: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }
}

@main
struct INODEApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene {
        WindowGroup("INODE") {
            RootView().frame(minWidth: 860, minHeight: 580)
        }
        .windowResizability(.contentSize)
    }
}

enum Section: String, CaseIterable, Identifiable {
    case junk = "System Junk", deep = "Deep Clean", apps = "Uninstaller", large = "Large Files"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .junk: return "sparkles"
        case .deep: return "wand.and.stars"
        case .apps: return "trash"
        case .large: return "doc.on.doc"
        }
    }
}

struct RootView: View {
    @State private var sel: Section? = .junk
    var body: some View {
        NavigationSplitView {
            List(Section.allCases, selection: $sel) { s in
                Label(s.rawValue, systemImage: s.icon).tag(s)
            }
            .navigationSplitViewColumnWidth(200)
            .listStyle(.sidebar)
        } detail: {
            switch sel {
            case .large: LargeFilesView()
            case .apps:  AppsView()
            case .deep:  JunkView(deep: true).id("deep")
            default:     JunkView().id("junk")
            }
        }
    }
}

/// A live job with real byte progress.
struct Work: Equatable { var label: String; var done: Int64; var total: Int64 }

/// Reassures the user that irreplaceable data is off-limits to every clean action.
struct ProtectedNote: View {
    var body: some View {
        Label("Protected: iPhone backups, Photos, Documents & iCloud are never deleted.",
              systemImage: "lock.shield")
            .font(.caption).foregroundStyle(.secondary)
    }
}

private extension View {
    func card() -> some View {
        padding(16)
            .background(RoundedRectangle(cornerRadius: 12)
                .fill(Color(nsColor: .controlBackgroundColor)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.quaternary, lineWidth: 1))
    }
}

// MARK: - System Junk

struct JunkView: View {
    var deep = false
    @State private var cats: [JunkCategory] = []
    @State private var scanning = false
    @State private var moved: Int64 = 0
    @State private var trash: Int64 = 0
    @State private var work: Work?
    @State private var emptyConfirm = false

    private var total: Int64 { cats.reduce(0) { $0 + $1.size } }
    private var busy: Bool { work != nil }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // hero
                HStack(alignment: .center, spacing: 16) {
                    Image(systemName: deep ? "wand.and.stars" : "sparkles").font(.system(size: 34)).foregroundStyle(.tint)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(cats.isEmpty ? (deep ? "Deep Clean" : "System Junk") : Scanner.human(total))
                            .font(.system(size: 30, weight: .bold))
                        Text(cats.isEmpty ? (deep ? "Reclaim developer & system caches (Xcode, Gradle, npm…). Safe — apps rebuild them."
                                                  : "Find reclaimable cache & log files.")
                                          : "reclaimable across \(cats.count) locations")
                            .foregroundStyle(.secondary)
                        ProtectedNote()
                    }
                    Spacer()
                    Button(action: scan) {
                        Label(scanning ? "Scanning…" : "Scan", systemImage: "magnifyingglass")
                            .frame(minWidth: 90)
                    }
                    .controlSize(.large).buttonStyle(.borderedProminent)
                    .disabled(scanning || busy)
                }
                .card()

                if trash > 0 {
                    HStack(spacing: 12) {
                        Image(systemName: "trash").foregroundStyle(.orange)
                        VStack(alignment: .leading) {
                            Text("Trash holds \(Scanner.human(trash))").fontWeight(.medium)
                            Text("Emptying is what actually frees disk space.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Empty Trash", role: .destructive) { emptyConfirm = true }
                            .disabled(busy)
                    }
                    .card()
                }

                if let work {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(work.label).fontWeight(.medium)
                        ProgressView(value: Double(work.done), total: Double(max(work.total, 1)))
                        Text("\(Scanner.human(work.done)) / \(Scanner.human(work.total))")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .card()
                    .transition(.opacity)
                }

                if moved > 0 && work == nil {
                    Label("Moved \(Scanner.human(moved)) to Trash — empty above to reclaim.",
                          systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }

                // categories
                if !cats.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(cats) { c in
                            HStack(spacing: 12) {
                                Image(systemName: icon(c.name)).frame(width: 22).foregroundStyle(.tint)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(c.name).fontWeight(.medium)
                                    Text(c.url.path).font(.caption).foregroundStyle(.secondary)
                                        .lineLimit(1).truncationMode(.middle)
                                }
                                Spacer()
                                Text("\(c.items) items").font(.caption).foregroundStyle(.secondary)
                                Text(Scanner.human(c.size)).monospacedDigit().frame(width: 70, alignment: .trailing)
                                Button("Clean") { clean(c) }.disabled(busy)
                            }
                            .padding(.vertical, 10).padding(.horizontal, 4)
                            if c.id != cats.last?.id { Divider() }
                        }
                    }
                    .card()
                } else if scanning {
                    HStack { ProgressView().controlSize(.small); Text("Scanning caches, logs, saved state…").foregroundStyle(.secondary) }
                        .card()
                }
            }
            .padding(20)
        }
        .navigationTitle("System Junk")
        .onAppear { refreshTrash() }
        .confirmationDialog("Permanently delete \(Scanner.human(trash)) from Trash? This cannot be undone.",
                            isPresented: $emptyConfirm, titleVisibility: .visible) {
            Button("Empty Trash", role: .destructive) { emptyTrash() }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func icon(_ name: String) -> String {
        switch name {
        case "Logs": return "doc.text"
        case "Saved App State": return "clock.arrow.circlepath"
        default: return "shippingbox"
        }
    }

    private func scan() {
        scanning = true; moved = 0; cats = []
        let deep = deep
        Task.detached(priority: .userInitiated) {
            let r = Cleaner.scan(deep: deep)
            await MainActor.run { withAnimation { cats = r }; scanning = false }
        }
    }

    private func refreshTrash() {
        Task.detached(priority: .utility) {
            let t = Cleaner.trashSize()
            await MainActor.run { withAnimation { trash = t } }
        }
    }

    private func clean(_ c: JunkCategory) {
        withAnimation { work = Work(label: "Moving \(c.name) to Trash…", done: 0, total: c.size) }
        Task.detached(priority: .userInitiated) {
            let f = Cleaner.clean(c) { done, total in
                DispatchQueue.main.async {
                    withAnimation(.easeOut(duration: 0.2)) { work = Work(label: "Moving \(c.name) to Trash…", done: done, total: total) }
                }
            }
            await MainActor.run {
                withAnimation { moved += f; cats.removeAll { $0.id == c.id }; work = nil }
                refreshTrash()
            }
        }
    }

    private func emptyTrash() {
        withAnimation { work = Work(label: "Reclaiming disk from Trash…", done: 0, total: trash) }
        Task.detached(priority: .userInitiated) {
            _ = Cleaner.emptyTrash { done, total in
                DispatchQueue.main.async {
                    withAnimation(.easeOut(duration: 0.2)) { work = Work(label: "Reclaiming disk from Trash…", done: done, total: total) }
                }
            }
            await MainActor.run { withAnimation { trash = 0; moved = 0; work = nil } }
        }
    }
}

// MARK: - Uninstaller

struct AppsView: View {
    @State private var apps: [InstalledApp] = []
    @State private var loading = false
    @State private var work: Work?
    @State private var confirm: InstalledApp?
    @State private var freed: Int64 = 0

    private var busy: Bool { work != nil }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 16) {
                    Image(systemName: "trash").font(.system(size: 34)).foregroundStyle(.tint)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Uninstaller").font(.system(size: 30, weight: .bold))
                        Text("Remove an app and its leftover support files.").foregroundStyle(.secondary)
                        ProtectedNote()
                    }
                    Spacer()
                    Button(action: load) { Label(loading ? "Scanning…" : "Rescan", systemImage: "arrow.clockwise") }
                        .controlSize(.large).buttonStyle(.borderedProminent).disabled(loading || busy)
                }
                .card()

                if freed > 0 && work == nil {
                    Label("Uninstalled \(Scanner.human(freed)) to Trash — empty Trash to reclaim.",
                          systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                }

                if let work {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(work.label).fontWeight(.medium)
                        ProgressView(value: Double(work.done), total: Double(max(work.total, 1)))
                        Text("\(Scanner.human(work.done)) / \(Scanner.human(work.total))")
                            .font(.caption).foregroundStyle(.secondary)
                    }.card().transition(.opacity)
                }

                if loading {
                    HStack { ProgressView().controlSize(.small); Text("Scanning /Applications…").foregroundStyle(.secondary) }.card()
                } else if !apps.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(apps) { app in
                            HStack(spacing: 12) {
                                Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                                    .resizable().frame(width: 30, height: 30)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(app.name).fontWeight(.medium)
                                    Text(app.leftovers.isEmpty ? "no leftovers"
                                         : "\(app.leftovers.count) support items · \(Scanner.human(app.leftoverSize))")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(Scanner.human(app.total)).monospacedDigit().frame(width: 74, alignment: .trailing)
                                Button("Uninstall", role: .destructive) { confirm = app }.disabled(busy)
                            }
                            .padding(.vertical, 8).padding(.horizontal, 4)
                            if app.id != apps.last?.id { Divider() }
                        }
                    }.card()
                } else {
                    ContentUnavailableView("No apps scanned", systemImage: "trash",
                        description: Text("Hit Rescan to list installed apps.")).card()
                }
            }
            .padding(20)
        }
        .navigationTitle("Uninstaller")
        .onAppear { if apps.isEmpty { load() } }
        .confirmationDialog(confirm.map { "Move \($0.name) and \($0.leftovers.count) support files (\(Scanner.human($0.total))) to Trash?" } ?? "",
                            isPresented: Binding(get: { confirm != nil }, set: { if !$0 { confirm = nil } }),
                            titleVisibility: .visible) {
            if let app = confirm {
                Button("Uninstall", role: .destructive) { uninstall(app) }
            }
            Button("Cancel", role: .cancel) { confirm = nil }
        }
    }

    private func load() {
        loading = true
        Task.detached(priority: .userInitiated) {
            let r = Uninstaller.installedApps()
            await MainActor.run { withAnimation { apps = r }; loading = false }
        }
    }

    private func uninstall(_ app: InstalledApp) {
        confirm = nil
        withAnimation { work = Work(label: "Uninstalling \(app.name)…", done: 0, total: app.total) }
        Task.detached(priority: .userInitiated) {
            let f = Uninstaller.uninstall(app) { done, total in
                DispatchQueue.main.async {
                    withAnimation(.easeOut(duration: 0.2)) { work = Work(label: "Uninstalling \(app.name)…", done: done, total: total) }
                }
            }
            await MainActor.run {
                withAnimation { freed += f; apps.removeAll { $0.id == app.id }; work = nil }
            }
        }
    }
}

// MARK: - Large Files

struct LargeFilesView: View {
    @State private var folder = FileManager.default.homeDirectoryForCurrentUser
    @State private var files: [ScannedFile] = []
    @State private var scanning = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    Image(systemName: "doc.on.doc").font(.system(size: 30)).foregroundStyle(.tint)
                    VStack(alignment: .leading) {
                        Text("Large Files").font(.system(size: 26, weight: .bold))
                        Text(folder.path).font(.caption).foregroundStyle(.secondary)
                            .lineLimit(1).truncationMode(.middle)
                    }
                    Spacer()
                    Button("Choose…", action: pickFolder)
                    Button(action: scan) { Label(scanning ? "Scanning…" : "Scan", systemImage: "magnifyingglass") }
                        .buttonStyle(.borderedProminent).disabled(scanning)
                }
                .card()

                if scanning {
                    HStack { ProgressView().controlSize(.small); Text("Scanning \(folder.lastPathComponent)…").foregroundStyle(.secondary) }.card()
                } else if !files.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(files, id: \.url) { f in
                            HStack {
                                Text(Scanner.human(f.size)).monospacedDigit()
                                    .frame(width: 74, alignment: .trailing).foregroundStyle(.tint)
                                Text(f.url.lastPathComponent).lineLimit(1)
                                Spacer()
                                Button {
                                    NSWorkspace.shared.activateFileViewerSelecting([f.url])
                                } label: { Image(systemName: "magnifyingglass.circle") }
                                .buttonStyle(.borderless).help("Reveal in Finder")
                            }
                            .padding(.vertical, 7).padding(.horizontal, 4)
                            if f.url != files.last?.url { Divider() }
                        }
                    }
                    .card()
                } else {
                    ContentUnavailableView("No results", systemImage: "doc.on.doc",
                        description: Text("Pick a folder and Scan to find its largest files.")).card()
                }
            }
            .padding(20)
        }
        .navigationTitle("Large Files")
    }

    private func pickFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true; panel.canChooseFiles = false
        panel.directoryURL = folder
        if panel.runModal() == .OK, let url = panel.url { folder = url }
    }

    private func scan() {
        scanning = true; files = []
        let root = folder
        Task.detached(priority: .userInitiated) {
            let r = Scanner.largestFiles(under: root, limit: 100)
            await MainActor.run { withAnimation { files = r }; scanning = false }
        }
    }
}
