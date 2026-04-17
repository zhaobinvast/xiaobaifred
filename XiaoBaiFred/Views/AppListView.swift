import SwiftUI

struct AppListView: View {
    @Binding var searchText: String
    let onDismiss: () -> Void
    @StateObject private var appService = AppService.shared

    var filteredApps: [AppItem] {
        appService.search(searchText)
    }

    var body: some View {
        if filteredApps.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "app.dashed")
                    .font(.largeTitle)
                    .foregroundColor(.secondary)
                Text("No apps found")
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List {
                ForEach(filteredApps) { app in
                    AppRow(app: app)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            onDismiss()
                            appService.launch(app)
                        }
                }
            }
            .listStyle(.plain)
        }
    }
}

struct AppRow: View {
    let app: AppItem

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: app.icon)
                .resizable()
                .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(app.name)
                    .font(.body)
            }

            Spacer()
        }
        .padding(.vertical, 2)
    }
}
