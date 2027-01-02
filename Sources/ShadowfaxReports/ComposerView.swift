#if canImport(UIKit)
    import QuickLook
    import SwiftUI
    import UIKit

    /// The window's clear root, which puts up the composer as a sheet as soon as it is there.
    struct ReportHost: View {
        let composer: Composer
        let environment: EnvironmentValues?
        let closed: @MainActor () -> Void
        /// Not private: the window makes this view, and a private one would take the initialiser with it.
        @State var isShown = false

        var body: some View {
            Color.clear
                .ignoresSafeArea()
                .onAppear { isShown = true }
                .sheet(isPresented: $isShown, onDismiss: closed) {
                    ReportSheet(composer: composer) { isShown = false }
                }
                // What the app set, as the menu's row saw it. Outside `.sheet`, as the core sets it for the menu.
                .transformEnvironment(\.self) { $0 = environment ?? $0 }
        }
    }

    /// The composer, and after Send what became of the report.
    private struct ReportSheet: View {
        let composer: Composer
        let close: @MainActor () -> Void
        @State private var detent: PresentationDetent = .large

        var body: some View {
            Group {
                switch composer.phase {
                case .writing:
                    ComposerScreen(composer: composer, close: close)
                case .sending:
                    SendingScreen(stop: composer.stop)
                case .sent:
                    SentScreen(done: close)
                case let .notSent(error):
                    NotSentScreen(error: error, tryAgain: composer.send, back: composer.back)
                }
            }
            .presentationDetents(composer.isWriting ? [.large] : [.medium, .large], selection: $detent)
            .onChange(of: composer.isWriting) { _, isWriting in detent = isWriting ? .large : .medium }
            .interactiveDismissDisabled(!composer.maySwipeAway)
        }
    }

    private extension View {
        /// Before iOS 26, tells `drag` when a finger scrolls this scroll view and when it lets go.
        @ViewBuilder
        func noting(dragsIn drag: Binding<PageDrag>) -> some View {
            if #available(iOS 26, *) {
                self
            } else {
                onScrollPhaseChange { old, new in
                    if new == .interacting {
                        drag.wrappedValue.began()
                    } else if old == .interacting {
                        drag.wrappedValue.ended()
                    }
                }
            }
        }
    }

    /// The system's close button from iOS 26, and before it a plain one that says "Cancel".
    private struct CancelButton: View {
        let action: @MainActor () -> Void

        var body: some View {
            if #available(iOS 26, *) {
                Button(role: .cancel, action: action)
            } else {
                Button(role: .cancel, action: action) {
                    Text(ReportsWords.cancel)
                }
            }
        }
    }

    /// The system's round button with an arrow from iOS 26, and before it a plain one that says "Send".
    private struct SendButton: View {
        let action: @MainActor () -> Void

        var body: some View {
            if #available(iOS 26, *) {
                Button(role: .confirm, action: action) {
                    Label {
                        Text(ReportsWords.send)
                    } icon: {
                        Image(systemName: "arrow.up")
                    }
                }
            } else {
                Button(action: action) {
                    Text(ReportsWords.send)
                        .bold()
                }
            }
        }
    }

    /// The report itself: where it goes, the words, the pictures as pictures and every other part in place.
    private struct ComposerScreen: View {
        @Bindable var composer: Composer
        let close: @MainActor () -> Void
        @State private var path: [Int] = []
        /// A file that the system's preview shows.
        @State private var file: URL?
        @FocusState private var isInWords: Bool
        /// Told of on iOS 18 alone: see `PageDrag`.
        @State private var drag = PageDrag()

        var body: some View {
            NavigationStack(path: $path) {
                // One page, as an email is written: where it goes and a line under it, then the words and the
                // pictures with nothing around them. Only the other parts are cards.
                ScrollView {
                    VStack(spacing: 0) {
                        HStack {
                            Text(ReportsWords.to)
                                .foregroundStyle(.secondary)
                            Text(ReportsWords.share)
                        }
                        .accessibilityElement(children: .combine)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .padding(.horizontal)
                        Divider()
                        report
                            .padding()
                    }
                }
                .noting(dragsIn: $drag)
                .scrollDismissesKeyboard(.interactively)
                .navigationTitle(Text(ReportsWords.newReport))
                .navigationBarTitleDisplayMode(.inline)
                .navigationDestination(for: Int.self) { PartScreen(composer: composer, id: $0) }
                .quickLookPreview($file)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        CancelButton(action: close)
                            .accessibilityIdentifier("composer.cancel")
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        SendButton(action: composer.send)
                            .disabled(!composer.canSend)
                            .accessibilityIdentifier("composer.send")
                    }
                }
            }
        }

        /// Under the line: what is written, and everything that goes with it.
        private var report: some View {
            VStack(alignment: .leading, spacing: 14) {
                TextField(text: $composer.words, prompt: Text(ReportsWords.prompt), axis: .vertical) {
                    Text(ReportsWords.prompt)
                }
                .lineLimit(3...)
                .focused($isInWords)
                .accessibilityIdentifier("composer.words")
                if composer.hasNothing {
                    Text(ReportsWords.nothingYet)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if !pictures.isEmpty {
                    ScrollView(.horizontal) {
                        HStack(alignment: .top, spacing: 16) {
                            ForEach(pictures) { item in
                                PictureTile(item: item, open: { open(item) }, remove: { remove(item) })
                            }
                        }
                    }
                    .noting(dragsIn: $drag)
                }
                ForEach(others) { item in
                    PartCard(item: item, open: { open(item) }, remove: { remove(item) })
                }
                Text(verbatim: footer)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }

        private var pictures: [ReportAssembly.Item] {
            composer.parts.filter { $0.state.made?.isStill == true }
        }

        private var others: [ReportAssembly.Item] {
            composer.parts.filter { $0.state.made?.isStill != true }
        }

        /// How many parts and how large, what goes outside any part, and that nothing has gone yet.
        private var footer: String {
            var lines: [LocalizedStringResource] = []
            let made = composer.parts.count { $0.state.made != nil }
            if made > 0 {
                let size = Int64(composer.size).formatted(.byteCount(style: .file))
                lines.append(made == 1 ? ReportsWords.onePart(size) : ReportsWords.parts(made, size))
            }
            lines.append(ReportsWords.goesToo(
                ReportArchive.model, "\(ReportArchive.systemName) \(ReportArchive.systemVersion)",
            ))
            lines.append(ReportsWords.staysHere)
            return lines.map { String(localized: $0) }.joined(separator: " ")
        }

        /// Every button of the page comes here or to `remove`, so a drag is kept from both in one place each.
        private func open(_ item: ReportAssembly.Item) {
            guard !drag.tookThePress(), let made = item.state.made else { return }
            // Whoever opens a part has stopped writing. A keyboard left up comes back with the page, and the page has
            // been seen to leave that one no room: the last parts stayed under it.
            isInWords = false
            if made.isStill || made.kind == .text || made.kind == .values {
                path.append(item.id)
            } else {
                // Where no copy can be made, as on a full phone, the preview names the report's own.
                file = (try? composer.assembly.titled(item.id)) ?? made.url
            }
        }

        private func remove(_ item: ReportAssembly.Item) {
            guard !drag.tookThePress() else { return }
            composer.remove(item.id)
        }
    }

    private struct SendingScreen: View {
        let stop: @MainActor () -> Void

        var body: some View {
            VStack(spacing: 20) {
                Text(ReportsWords.sending)
                    .font(.headline)
                ProgressView()
                // "To" and where to come back with the first destination that is more than the share sheet.
                Button(action: stop) {
                    Label {
                        Text(ReportsWords.stop)
                    } icon: {
                        Image(systemName: "stop.fill")
                    }
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("sending.stop")
            }
            .padding()
        }
    }

    private struct SentScreen: View {
        let done: @MainActor () -> Void

        var body: some View {
            ContentUnavailableView {
                Label {
                    Text(ReportsWords.sent)
                } icon: {
                    Image(systemName: "checkmark")
                }
            } description: {
                Text(ReportsWords.sentDetail)
            } actions: {
                Button(action: done) { Text(ReportsWords.done) }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("sent.done")
            }
        }
    }

    private struct NotSentScreen: View {
        let error: any Error
        let tryAgain: @MainActor () -> Void
        let back: @MainActor () -> Void

        var body: some View {
            ContentUnavailableView {
                Label {
                    Text(ReportsWords.notSent)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
            } description: {
                Text(verbatim: error.localizedDescription)
                Text(ReportsWords.notSentDetail)
            } actions: {
                Button(action: tryAgain) { Text(ReportsWords.tryAgain) }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("notSent.tryAgain")
                Button(action: back) { Text(ReportsWords.back) }
                    .accessibilityIdentifier("notSent.back")
            }
        }
    }
#endif
