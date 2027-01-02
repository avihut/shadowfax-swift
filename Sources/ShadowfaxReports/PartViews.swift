#if canImport(UIKit)
    import Shadowfax
    import SwiftUI
    import UIKit

    /// A line as VoiceOver is to have it: without the marks that only lay it out (the core's `Ending.line`).
    private func spoken(_ text: some StringProtocol) -> String {
        String(text.filter { !"\u{200F}\u{2068}\u{2069}".contains($0) })
    }

    private struct RemoveButton: View {
        let item: ReportAssembly.Item
        /// Over a picture it is white on a dark ground, which shows on a light picture and a busy one.
        var isOnPicture = false
        let remove: @MainActor () -> Void

        var body: some View {
            Button(action: remove) {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(
                        isOnPicture ? .white : Color(.secondaryLabel),
                        isOnPicture ? .black.opacity(0.6) : Color(.tertiarySystemFill),
                    )
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
            }
            // Not a style that colours it with the app's tint.
            .buttonStyle(.plain)
            .accessibilityLabel(Text(ReportsWords.remove(item.shownTitle)))
            .accessibilityIdentifier("composer.part.\(item.id).remove")
        }
    }

    struct PictureTile: View {
        let item: ReportAssembly.Item
        let open: @MainActor () -> Void
        let remove: @MainActor () -> Void

        var body: some View {
            VStack(alignment: .leading) {
                Button(action: open) {
                    Group {
                        if let url = item.state.made?.url {
                            LoadedPicture(url: url)
                        }
                    }
                    .frame(width: 108, height: 234)
                    .clipShape(.rect(cornerRadius: 9))
                    .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(.separator) }
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(Text(ReportsWords.open(item.shownTitle)))
                .accessibilityIdentifier("composer.part.\(item.id).open")
                .overlay(alignment: .topTrailing) { RemoveButton(item: item, isOnPicture: true, remove: remove) }
                Text(verbatim: Ending.line([item.shownTitle]))
                    .accessibilityLabel(Text(verbatim: item.shownTitle))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 108, alignment: .leading)
            }
        }
    }

    private struct LoadedPicture: View {
        let url: URL
        var failed: @MainActor () -> Void = {}
        @State private var image: UIImage?

        var body: some View {
            Group {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                } else {
                    Image(systemName: "photo")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .task {
                image = await UIImage(contentsOfFile: url.path(percentEncoded: false))?.byPreparingForDisplay()
                if image == nil {
                    failed()
                }
            }
        }
    }

    /// A part that isn't a picture: its name and size, what is in it, and the button that removes it.
    struct PartCard: View {
        let item: ReportAssembly.Item
        let open: @MainActor () -> Void
        let remove: @MainActor () -> Void
        /// The first lines of a part that is text or values.
        @State private var text = ""

        var body: some View {
            VStack(alignment: .leading) {
                HStack {
                    VStack(alignment: .leading) {
                        Text(verbatim: Ending.line([item.shownTitle]))
                            .accessibilityLabel(Text(verbatim: item.shownTitle))
                            .font(.subheadline.bold())
                        if let made = item.state.made {
                            Text(Int64(made.size), format: .byteCount(style: .file))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    RemoveButton(item: item, remove: remove)
                }
                switch item.state {
                case let .made(made):
                    Group {
                        if text.isEmpty {
                            Button(action: open) {
                                Text(ReportsWords.open)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.borderless)
                        } else {
                            // What the part holds, to be read and not a link: plain, from the leading edge.
                            Button(action: open) {
                                Text(verbatim: text)
                                    .font(.footnote)
                                    .lineLimit(4)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(.rect)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text(verbatim: spoken(text)))
                        }
                    }
                    .accessibilityIdentifier("composer.part.\(item.id).open")
                    .task { text = await (try? PartText.read(made, limit: 2000)) ?? "" }
                case .failed:
                    Text(ReportsWords.failed)
                        .foregroundStyle(.red)
                case .offered, .making:
                    // Why Send waits: a part can take many seconds.
                    HStack {
                        ProgressView()
                        Text(ReportsWords.gettingReady)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: item.shownTitle))
                    .accessibilityValue(Text(ReportsWords.gettingReady))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 18))
            .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(.separator) }
        }
    }

    /// One part, whole.
    struct PartScreen: View {
        let composer: Composer
        let id: Int

        var body: some View {
            if let item = composer.parts.first(where: { $0.id == id }), let made = item.state.made {
                Group {
                    if made.kind == .picture {
                        WholePicture(url: made.url, title: item.shownTitle)
                    } else {
                        WholeText(made: made, title: item.shownTitle)
                    }
                }
                .navigationTitle(Text(verbatim: Ending.line([item.shownTitle])))
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    /// Said on a part's own page where its copy can't be read.
    private struct Unreadable: View {
        let title: String

        var body: some View {
            ContentUnavailableView {
                Label {
                    Text(ReportsWords.unreadable(title))
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
            }
        }
    }

    private struct WholePicture: View {
        let url: URL
        let title: String
        @State private var isUnreadable = false

        var body: some View {
            if isUnreadable {
                Unreadable(title: title)
            } else {
                LoadedPicture(url: url) { isUnreadable = true }
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: title))
                    .accessibilityIdentifier("part.picture")
            }
        }
    }

    private struct WholeText: View {
        let made: ReportAssembly.Made
        let title: String
        @State private var lines: [Substring] = []
        @State private var isUnreadable = false

        var body: some View {
            ScrollView {
                // Line by line, and only those on the screen: a log can be very long.
                LazyVStack(alignment: .leading) {
                    ForEach(lines.indices, id: \.self) { index in
                        Text(verbatim: String(lines[index].isEmpty ? " " : lines[index]))
                            .accessibilityLabel(Text(verbatim: spoken(lines[index])))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            .font(made.kind == .text ? .footnote.monospaced() : .body)
            .textSelection(.enabled)
            .overlay {
                if isUnreadable {
                    Unreadable(title: title)
                }
            }
            .task {
                let read = await PartText.lines(made)
                lines = read ?? []
                isUnreadable = read == nil
            }
        }
    }
#endif
