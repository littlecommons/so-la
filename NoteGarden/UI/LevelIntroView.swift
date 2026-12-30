import SwiftUI

/// A lesson. Levels that teach landmarks have two short pages: the landmarks, then the notes counted from them.
struct LevelIntroView: View {
    enum Page { case landmarks, notes }

    let level: Level
    let store: Store
    let page: Page
    let next: () -> Void

    private var naming: Naming { store.settings.naming }
    private var new: String { Landmark.list(level.newLandmarks, naming) }

    var body: some View {
        Group {
            if page == .notes {
                Spread(spacing: 26) {
                    title(level.newLandmarks.isEmpty ? "the notes between" : "new notes", countText)
                } second: {
                    staffs
                    if !level.newLandmarks.isEmpty { quizNote }
                } foot: { startButton }
            } else {
                Spread(spacing: 26) {
                    title(level.id == 1 ? "your first landmark" : level.title(naming), landmarkText)
                } second: {
                    if level.id == 11 { staffs } else { LandmarkMap(naming: naming, landmarks: mapped, new: level.newLandmarks, step: 11) }
                    if !level.newLandmarks.isEmpty {
                        Text((level.newLandmarks.count == 1 ? new + " " : "") + level.teaching(naming)).column()
                    }
                } foot: {
                    if level.hasNotesPage {
                        LessonButton(level.newLandmarks.isEmpty ? "next, the notes between" : "next, the new notes", action: next)
                    } else {
                        startButton
                    }
                }
            }
        }
        .paperPage("level \(level.id)")
    }

    private var startButton: some View {
        LessonButton(store.progress.isComplete(level) ? "practice again" : "start level \(level.id)",
                     note: "\(level.questionCount) questions, \(level.passCount) right to pass", action: next)
    }

    private func title(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.largeTitle.weight(.medium)).accessibilityAddTraits(.isHeader)
            Text(notes: text, size: 20).font(.title3).foregroundStyle(Theme.soft)
        }
        .column()
    }

    private var staffs: some View {
        VStack(spacing: 0) {
            // Two rows have no room for more than the names. The arrows still count.
            ForEach(level.lesson.indices, id: \.self) { row in
                StepStaff(notes: level.lesson[row], clef: level.clef, landmarks: level.landmarks, naming: naming,
                          namesOnly: level.lesson.count > 1)
            }
        }
    }

    /// The landmarks on this level's own staff, once there is no new one to add to the rest.
    private var mapped: [Landmark] {
        let middle = Landmark.middle.note.staffIndex
        guard level.newLandmarks.isEmpty, level.clef != .both else { return level.landmarks }
        return level.landmarks.filter { level.clef == .bass ? $0.note.staffIndex <= middle : $0.note.staffIndex >= middle }
    }

    /// The landmarks already known, then the new one.
    private var landmarkText: String {
        if level.newLandmarks.isEmpty { return level.teaching(naming) }
        if level.id == 1 {
            return "learn a few notes by heart, and count from the nearest one to read the rest. those few are your landmarks."
        }
        let known = level.landmarks.filter { !level.newLandmarks.contains($0) }
        let count = ["", "", "two", "three", "four", "five", "six", "seven"]
        return "you know \(known.count == 1 ? Landmark.list(known, naming) : "\(count[known.count]) landmarks"). here \(level.newLandmarks.count == 1 ? "is a new one" : "are two new ones")."
    }

    private var countText: String {
        if level.newLandmarks.isEmpty { return "find the nearest landmark, then count one or two steps." }
        let start = level.lesson[0].count == level.notes.count && level.newLandmarks.count == 1 ? new : "the nearest landmark"
        return "count from \(start). each line or space is one step."
    }

    private var quizNote: some View {
        Text(level.review.isEmpty ? "these are the only notes in the quiz."
             : "the quiz asks for these, and \(level.reviewQuestions.count == 1 ? "once" : "twice") for a landmark you already know.")
            .foregroundStyle(Theme.soft)
            .column()
    }
}

extension Level {
    /// Whether the notes have a page of their own, after the landmarks.
    var hasNotesPage: Bool { !newLandmarks.isEmpty || clef != .both && id != 11 }
}

extension View {
    /// A comfortable width for reading, centered on large screens.
    func column() -> some View {
        frame(maxWidth: 592, alignment: .leading)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity)
    }
}

/// The button at the foot of a lesson, always in reach.
struct LessonButton: View {
    let title: String
    let note: String?
    let action: () -> Void

    init(_ title: String, note: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.note = note
        self.action = action
    }

    var body: some View {
        VStack(spacing: 6) {
            Button(title, action: action).buttonStyle(MainButtonStyle())
            if let note { Text(note).font(.footnote).foregroundStyle(Theme.soft) }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 6)
        .frame(maxWidth: .infinity)
        .background(Theme.paper)
    }
}
