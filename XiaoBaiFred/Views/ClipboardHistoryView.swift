import SwiftUI

struct ClipboardHistoryView: View {
    @Binding var searchText: String
    let onDismiss: () -> Void
    @StateObject private var monitor = ClipboardMonitor.shared
    @State private var selectedIndex: Int = 0

    var filteredItems: [ClipboardItem] {
        let source: [ClipboardItem]
        if searchText.isEmpty {
            source = monitor.history
        } else {
            source = monitor.history.filter { item in
                switch item.contentType {
                case .text:
                    return item.textContent?.localizedCaseInsensitiveContains(searchText) ?? false
                case .file:
                    return item.filePath?.localizedCaseInsensitiveContains(searchText) ?? false
                case .image:
                    return false
                }
            }
        }
        var seen = Set<String>()
        var result: [ClipboardItem] = []
        for item in source {
            let key: String
            switch item.contentType {
            case .text: key = "t:" + (item.textContent ?? "")
            case .file: key = "f:" + (item.filePath ?? "")
            case .image: key = "i:" + (item.imageData.map { String($0.hashValue) } ?? "")
            }
            if !seen.contains(key) {
                seen.insert(key)
                result.append(item)
            }
        }
        return result
    }

    var body: some View {
        if filteredItems.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "doc.on.clipboard")
                    .font(.largeTitle)
                    .foregroundColor(.secondary)
                Text("No clipboard history")
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(Array(filteredItems.enumerated()), id: \.element.id) { index, item in
                            ClipboardItemRow(item: item, isSelected: index == selectedIndex)
                                .id(index)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    selectedIndex = index
                                    pasteAndDismiss(item)
                                }
                                .contextMenu {
                                    Button("Delete") {
                                        if let id = item.id {
                                            StorageManager.shared.deleteClipboardItem(id: id)
                                            monitor.refreshHistory()
                                        }
                                    }
                                }
                        }
                    }
                }
                .background(
                    KeyEventHandler(
                        onReturn: {
                            guard selectedIndex < filteredItems.count else { return }
                            pasteAndDismiss(filteredItems[selectedIndex])
                        },
                        onUp: {
                            if selectedIndex > 0 {
                                selectedIndex -= 1
                                proxy.scrollTo(selectedIndex, anchor: .center)
                            }
                        },
                        onDown: {
                            if selectedIndex < filteredItems.count - 1 {
                                selectedIndex += 1
                                proxy.scrollTo(selectedIndex, anchor: .center)
                            }
                        }
                    )
                )
            }
            .onAppear {
                selectedIndex = 0
            }
        }
    }

    private func pasteAndDismiss(_ item: ClipboardItem) {
        // 先关闭面板（会激活上一个应用）
        onDismiss()
        // 等上一个应用获得焦点后再粘贴
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            monitor.paste(item: item)
        }
    }
}

struct ClipboardItemRow: View {
    let item: ClipboardItem
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 10) {
            itemIcon
                .frame(width: 24)
                .foregroundColor(isSelected ? .white : .secondary)

            VStack(alignment: .leading, spacing: 2) {
                itemContent
                    .lineLimit(2)
                    .font(.body)
            }

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(isSelected ? Color.accentColor : Color.clear)
        .foregroundColor(isSelected ? .white : .primary)
        .cornerRadius(6)
        .padding(.horizontal, 4)
    }

    @ViewBuilder
    private var itemIcon: some View {
        switch item.contentType {
        case .text:
            Image(systemName: "doc.text")
        case .image:
            Image(systemName: "photo")
        case .file:
            Image(systemName: "doc")
        }
    }

    @ViewBuilder
    private var itemContent: some View {
        switch item.contentType {
        case .text:
            Text(item.textContent ?? "")
        case .image:
            if let data = item.imageData, let nsImage = NSImage(data: data) {
                Image(nsImage: nsImage)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 40)
            } else {
                Text("[Image]")
            }
        case .file:
            Text(item.filePath ?? "")
                .foregroundColor(isSelected ? .white : .blue)
        }
    }
}
