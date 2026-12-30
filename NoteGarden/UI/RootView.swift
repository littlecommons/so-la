import SwiftUI

enum Route: Hashable {
    case levels, order, intro(Int), notes(Int), play(Int), freePlay, stats, help
}

struct RootView: View {
    @State private var store = Store()
    @State private var path: [Route] = []
    @State private var showsSettings = false

    var body: some View {
        NavigationStack(path: $path) {
            HomeMenu(items: menu, next: next) { showsSettings = true }
                .toolbar(.hidden, for: .navigationBar)
                .navigationTitle(appName)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .levels: LevelsView(store: store) { path.append(lesson($0)) }
                    case .order: NoteOrderView(naming: store.settings.naming) { path.append(.intro(1)) }
                    case .intro(let id):
                        let level = Level.all[id - 1]
                        LevelIntroView(level: level, store: store, page: .landmarks) {
                            path.append(level.hasNotesPage ? .notes(id) : .play(id))
                        }
                    case .notes(let id): LevelIntroView(level: Level.all[id - 1], store: store, page: .notes) { path.append(.play(id)) }
                    case .play(let id):
                        LevelPlayView(level: Level.all[id - 1], store: store) { path = [.levels, .intro(id + 1)] }
                            back: { path.removeLast() }
                            openMenu: { path = [] }
                    case .freePlay: PracticeView(store: store) { showsSettings = true }
                    case .stats: StatsView(stats: store.stats, progress: store.progress)
                    case .help: HelpView(naming: store.settings.naming)
                    }
                }
        }
        .tint(Theme.accent)
        .sheet(isPresented: $showsSettings) {
            SettingsView(settings: store.settings) { store.settings = $0 }
        }
        #if DEBUG
        .task { Snapshot.apply(store: store, path: &path, showsSettings: &showsSettings) }
        #endif
    }

    /// Level 1 begins with the order of the names. Once it is done, that page stays in help.
    private func lesson(_ id: Int) -> Route {
        id == 1 && !store.progress.isComplete(Level.all[0]) ? .order : .intro(id)
    }

    private var menu: [HomeMenu.Item] {
        let done = store.progress.completedCount
        let settings = store.settings
        // The notes in the four spaces, from the lowest up: F, A, C, E.
        return [
            .init(id: "levels", title: "levels",
                  detail: done == 0 ? "\(Level.all.count) to go" : done == Level.all.count ? "all \(done) done" : "\(done) of \(Level.all.count) done",
                  note: Note(letter: 3, accidental: 0, octave: 4), isMain: true) { path.append(.levels) },
            .init(id: "freePlay", title: "free play",
                  detail: "\(settings.scale.title(settings.naming)), \(settings.clef == .both ? "both clefs" : settings.clef.title + " clef")",
                  note: Note(letter: 5, accidental: 0, octave: 4)) { path.append(.freePlay) },
            .init(id: "stats", title: "stats",
                  detail: store.stats.attempts == 0 ? "nothing read yet" : "\(store.stats.accuracy)% right so far",
                  note: Note(letter: 0, accidental: 0, octave: 5)) { path.append(.stats) },
            .init(id: "help", title: "help", detail: "nine landmarks",
                  note: Note(letter: 2, accidental: 0, octave: 5)) { path.append(.help) },
        ]
    }

    private var next: HomeMenu.Next {
        guard let level = Level.all.first(where: { !store.progress.isComplete($0) }) else {
            return .init(title: "read some notes", detail: "all \(Level.all.count) levels are done") { path.append(.freePlay) }
        }
        return .init(title: level.id == 1 ? "start with level 1" : "continue with level \(level.id)",
                     detail: level.title(store.settings.naming)) { path = [.levels, lesson(level.id)] }
    }
}

extension View {
    /// The look of a screen for reading: paper, ink and serif, with its name in the bar.
    func paperPage(_ title: String) -> some View {
        foregroundStyle(Theme.ink)
            .fontDesign(.serif)
            .background(Theme.paper.ignoresSafeArea())
            .barTitle(title, on: Theme.paper)
    }

    func barTitle(_ title: String, on color: Color) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(color, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title).font(.system(.headline, design: .serif)).foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                }
            }
    }
}
