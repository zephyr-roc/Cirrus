import SwiftUI

struct SafariExtensionPicker: View {
    let installed: Set<String>
    let select: (URL) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var entries: [SafariExtensionCatalog.Entry]?
    @State private var filter = ""
    @State private var refresh = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Safari Extensions", systemImage: "safari").font(.title2.weight(.semibold))
            Text("Review a copy of an installed web extension. Safari permissions and data stay in Safari.")
                .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            TextField("Search apps and extensions", text: $filter).textFieldStyle(.roundedBorder)
            Group {
                if let entries {
                    let matches = entries.filter {
                        filter.isEmpty || ($0.name + " " + $0.app).localizedCaseInsensitiveContains(filter)
                    }
                    if matches.isEmpty {
                        ContentUnavailableView(filter.isEmpty ? "No Safari extensions found" : "No matches",
                            systemImage: "puzzlepiece.extension",
                            description: Text("Use Choose Folder to select an app outside Applications."))
                    } else {
                        List(matches) { entry in
                            HStack(spacing: 12) {
                                Image(systemName: "puzzlepiece.extension.fill").font(.title2)
                                    .foregroundStyle(.secondary).frame(width: 28)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(entry.name).lineLimit(1).fontWeight(.medium)
                                    Text([entry.app, entry.version].filter { !$0.isEmpty }.joined(separator: "  ·  "))
                                        .font(.callout).foregroundStyle(.secondary).lineLimit(2)
                                    if let reason = entry.reason {
                                        Text(reason).font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if installed.contains(entry.id) {
                                    Label("Added", systemImage: "checkmark").foregroundStyle(.secondary)
                                } else if entry.reason == nil {
                                    Button("Review…") {
                                        dismiss()
                                        select(entry.resources)
                                    }.buttonStyle(.bordered)
                                }
                            }.padding(.vertical, 5).help(entry.id)
                        }.listStyle(.inset)
                    }
                } else {
                    ProgressView("Looking in Applications…")
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
            HStack {
                Button("Refresh", systemImage: "arrow.clockwise") { refresh += 1 }
                Spacer()
                Button("Close") { dismiss() }.keyboardShortcut(.cancelAction)
            }
        }
        .multilineTextAlignment(.leading)
        .padding(22).frame(width: 510, height: 460)
        .task(id: refresh) {
            entries = nil
            let found = await Task.detached(priority: .userInitiated) { SafariExtensionCatalog.scan() }.value
            if !Task.isCancelled { entries = found }
        }
    }
}
