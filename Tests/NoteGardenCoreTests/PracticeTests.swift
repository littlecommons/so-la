import Foundation

func scaleSpellingAndOctaves() {
    var settings = PracticeSettings()
    settings.scale = .dMajor
    settings.lowerOctave = 3
    settings.upperOctave = 4
    expect(settings.notes.count == 14)
    expect(settings.notes.filter { $0.accidental == 1 }.map(\.letter) == [0, 3, 0, 3])
    settings.scale = .bFlatMajor
    expect(settings.notes.filter { $0.accidental == -1 }.map(\.letter) == [2, 6, 2, 6])
    settings.scale = .chromatic
    expect(settings.notes.count == 24)
    expect(settings.notes.filter { $0.octave == 3 && $0.accidental == 1 }.map(\.letter) == [0, 1, 3, 4, 5])
}

func typedAnswersRespectNotation() {
    let sharp = Note(letter: 3, accidental: 1, octave: 4)
    expect(sharp.accepts(" F# ", naming: .letters))
    expect(sharp.accepts("Fa♯", naming: .solfege))
    expect(!sharp.accepts("F", naming: .letters))
    expect(!sharp.accepts("Fa#", naming: .letters))
    let flat = Note(letter: 6, accidental: -1, octave: 3)
    expect(flat.accepts("Sib", naming: .solfege))
    expect(flat.accepts("Ti♭", naming: .solfege))
    let g = Note(letter: 4, accidental: 1, octave: 4)
    expect(g.accepts("Sol#", naming: .solfege) && g.accepts("so♯", naming: .solfege))
    expect(!g.accepts("so", naming: .solfege) && !g.accepts("So#", naming: .letters))
    expect(flat.accepts("Bb", naming: .letters))
}

func filteredSequentialPracticeAndScoring() {
    var settings = PracticeSettings()
    settings.letters = [0, 4]
    settings.randomOrder = false
    settings.clef = .bass
    var exercise = Exercise()
    for note in settings.notes + [settings.notes[0]] {
        exercise.next(settings: settings)
        expect(exercise.question?.note == note)
        expect(exercise.question?.clef == .bass)
        expect(exercise.question?.choices.count == 2)
        expect(exercise.submit(note.name(.letters), naming: .letters) == true)
        expect(exercise.submit("wrong", naming: .letters) == nil)
    }
    expect(exercise.attempts == 5)
    expect(exercise.correct == 5)
    expect(exercise.streak == 5)
    exercise.next(settings: settings)
    expect(exercise.submit("wrong", naming: .letters) == false)
    expect(exercise.streak == 0)
}

func randomQuestionsHaveUniqueValidChoicesAndDoNotRepeat() {
    let settings = PracticeSettings()
    var exercise = Exercise()
    for _ in 0..<100 {
        let previous = exercise.question?.note
        exercise.next(settings: settings)
        let question = exercise.question!
        expect(question.note != previous)
        expect(question.choices.contains(question.note))
        expect(Set(question.choices.map(\.answerID)).count == 4)
        expect(question.choices.allSatisfy { settings.notes.contains($0) })
    }
}

func singleNoteAndEmptySetAreSafe() {
    var settings = PracticeSettings()
    settings.upperOctave = 4
    settings.letters = [0]
    var exercise = Exercise()
    exercise.next(settings: settings)
    exercise.next(settings: settings)
    expect(exercise.question?.choices.count == 1)
    settings.letters = []
    expect(!settings.isValid)
    exercise.next(settings: settings)
    expect(exercise.question == nil)
    expect(exercise.submit("C", naming: .letters) == nil)
    settings.lowerOctave = 7
    expect(settings.notes.isEmpty)
}

func settingsRoundTrip() throws {
    var settings = PracticeSettings()
    settings.clef = .both
    settings.naming = .solfege
    settings.letters = [1, 3, 5]
    let data = try JSONEncoder().encode(settings)
    try expect(try JSONDecoder().decode(PracticeSettings.self, from: data) == settings)
}

func landmarksMatchBothNamingSystems() {
    expect(Landmark.allCases.map { $0.label(.letters) } == [
        "cloud C", "flag F", "treble C", "treble G", "middle C",
        "bass F", "bass C", "ground G", "canyon C"
    ])
    expect(Landmark.allCases.map { $0.label(.solfege) } == [
        "cloud Do", "flag Fa", "treble Do", "treble Sol", "middle Do",
        "bass Fa", "bass Do", "ground Sol", "canyon Do"
    ])
    expect(Landmark.cloud.note == Note(letter: 0, accidental: 0, octave: 6))
    expect(Landmark.middle.note == Note(letter: 0, accidental: 0, octave: 4))
    expect(Landmark.canyon.note == Note(letter: 0, accidental: 0, octave: 2))
}

func scalesFollowTheNoteNames() {
    expect(Scale.allCases.map { $0.title(.letters) } == [
        "C major", "G major", "D major", "F major", "B♭ major", "A natural minor", "chromatic"
    ])
    expect(Scale.allCases.map { $0.title(.solfege) } == [
        "Do major", "Sol major", "Re major", "Fa major", "Si♭ major", "La natural minor", "chromatic"
    ])
}

func noteNamesStartWithWhatIsUsualNearby() {
    expect(Naming.usual(region: "MX", language: "en-MX") == .solfege)
    expect(Naming.usual(region: "US", language: "es-419") == .solfege)
    expect(Naming.usual(region: "CA", language: "fr_CA") == .solfege)
    expect(Naming.usual(region: "US", language: "en-US") == .letters)
    expect(Naming.usual(region: "DE", language: "de") == .letters)
    expect(Naming.usual(region: "CA", language: "en-CA") == .letters)
    expect(Naming.usual(region: "JP", language: "en-JP") == .letters)
    // When nothing is clear, it is Do Re Mi.
    expect(Naming.usual(region: nil, language: nil) == .solfege)
    expect(Naming.usual(region: "JP", language: "ja") == .solfege)

    // Names never change under someone who has already played.
    expect(PracticeSettings.first(hasPlayed: true, usual: .solfege).naming == .letters)
    expect(PracticeSettings.first(hasPlayed: false, usual: .solfege).naming == .solfege)
}

func statsAccumulateAndPersist() throws {
    var stats = PracticeStats()
    expect(stats.accuracy == 0)
    stats.startSession()
    stats.record(correct: true, clef: .treble)
    stats.record(correct: true, clef: .bass)
    stats.record(correct: false, clef: .bass)
    expect(stats.attempts == 3 && stats.correct == 2)
    expect(stats.accuracy == 66 && stats.bestStreak == 2 && stats.currentStreak == 0)
    expect(stats.treble.accuracy == 100 && stats.bass.accuracy == 50)
    stats.startSession()
    expect(stats.sessions == 2 && stats.bestStreak == 2)
    let data = try JSONEncoder().encode(stats)
    try expect(try JSONDecoder().decode(PracticeStats.self, from: data) == stats)
}

func levelsUnlockInOrderAndPreserveBestScore() throws {
    let levels = Level.all
    expect(levels.count == 12)
    expect(levels.map(\.id) == Array(1...12))
    var progress = LevelProgress()
    expect(progress.isUnlocked(levels[0]))
    expect(!progress.isUnlocked(levels[1]))
    progress.record(score: 7, for: levels[0])
    expect(!progress.isComplete(levels[0]))
    expect(!progress.isUnlocked(levels[1]))
    progress.record(score: 8, for: levels[0])
    expect(progress.isComplete(levels[0]))
    expect(progress.isUnlocked(levels[1]))
    progress.record(score: 6, for: levels[0])
    expect(progress.bestScore(for: levels[0]) == 8)
    expect(progress.attempts[1] == 3)
    expect(progress.completedCount == 1)
    let data = try JSONEncoder().encode(progress)
    try expect(try JSONDecoder().decode(LevelProgress.self, from: data) == progress)
    for level in levels.dropFirst() { progress.record(score: level.passCount, for: level) }
    expect(progress.completedCount == 12)
}

func levelQuestionsMatchTheCurriculum() {
    let levels = Level.all
    expect(levels[0].notes == [
        Note(letter: 0, accidental: 0, octave: 4),
        Note(letter: 1, accidental: 0, octave: 4),
        Note(letter: 2, accidental: 0, octave: 4)
    ])
    expect(levels[0].title(.solfege) == "around middle Do")
    expect(levels[6].title(.solfege) == "ground Sol to canyon Do")
    expect(levels[10].notes.contains { $0.accidental == 1 })
    expect(levels[10].notes.contains { $0.accidental == -1 })
    expect(levels[11].questionCount == 15 && levels[11].passCount == 12)
    for level in levels {
        expect(level.focus.allSatisfy { level.notes.contains($0) })
        expect(Set(level.notes.map(\.answerID)).count >= 3)
        var exercise = Exercise()
        for _ in 0..<30 {
            exercise.next(notes: level.notes, clef: level.clef, mixedClefByRegister: true)
            let question = exercise.question!
            expect(level.notes.contains(question.note))
            expect(question.clef == level.displayClef(for: question.note))
            expect(question.choices.contains(question.note))
        }
    }
}

func positionsAreDescribedWithoutNamingTheNote() {
    func n(_ letter: Int, _ octave: Int) -> Note { Note(letter: letter, accidental: 0, octave: octave) }
    expect(n(2, 4).place(in: .treble) == "on the bottom line")
    expect(n(4, 4).place(in: .treble) == "on the second line")
    expect(n(6, 4).place(in: .treble) == "on the middle line")
    expect(n(3, 5).place(in: .treble) == "on the top line")
    expect(n(3, 4).place(in: .treble) == "in the first space")
    expect(n(2, 5).place(in: .treble) == "in the fourth space")
    expect(n(1, 4).place(in: .treble) == "just below the staff")
    expect(n(0, 4).place(in: .treble) == "on the first ledger line below the staff")
    expect(n(6, 3).place(in: .treble) == "just below the first ledger line below the staff")
    expect(n(4, 5).place(in: .treble) == "just above the staff")
    expect(n(0, 6).place(in: .treble) == "on the second ledger line above the staff")
    expect(n(0, 4).place(in: .bass) == "on the first ledger line above the staff")
    expect(n(3, 3).place(in: .bass) == "on the fourth line")
    expect(n(0, 2).ledgerSteps(in: .bass) == [-2, -4])
    expect(n(0, 6).ledgerSteps(in: .treble) == [10, 12])
    expect(n(4, 4).ledgerSteps(in: .treble).isEmpty)
    // VoiceOver reads this before the answer, so no two spots may sound alike.
    for clef in [Clef.treble, .bass] {
        let all = (1...6).flatMap { octave in (0...6).map { n($0, octave) } }
        expect(Set(all.map { $0.spokenPlace(in: clef) }).count == all.count)
    }
}

func hintsCountFromTheNearestLandmark() {
    func hint(_ letter: Int, _ octave: Int, _ accidental: Int, _ clef: Clef) -> String? {
        Landmark.hint(for: Note(letter: letter, accidental: accidental, octave: octave), in: clef, naming: .letters)
    }
    expect(hint(1, 4, 0, .treble) == "one step up from middle C")
    expect(hint(4, 4, 0, .treble) == "it’s treble G, a landmark")
    expect(hint(4, 4, 1, .treble) == "where treble G sits")
    expect(hint(1, 2, 0, .bass) == "one step up from canyon C")
    expect(hint(3, 1, 0, .bass) == "four steps down from canyon C")
    expect(hint(0, 1, 0, .bass) == nil)
    expect(hint(0, 4, 0, .bass) == "it’s middle C, a landmark")

    // A level never counts from a landmark that comes later.
    let levels = Level.all
    expect(levels[0].landmarks == [.middle] && levels[1].landmarks == [.trebleG, .middle])
    expect(levels[6].landmarks == Landmark.allCases && levels[11].landmarks == Landmark.allCases)
    let e = Note(letter: 2, accidental: 0, octave: 4)
    expect(Landmark.hint(for: e, in: .treble, naming: .letters, from: levels[0].landmarks) == "two steps up from middle C")
    for level in levels.prefix(8) {
        for note in level.notes {
            expect(Landmark.hint(for: note, in: level.displayClef(for: note), naming: .letters, from: level.landmarks) != nil)
        }
    }
}

func lessonsBuildUpLandmarkByLandmark() {
    let levels = Level.all
    expect(levels.prefix(7).map(\.newLandmarks) == [[.middle], [.trebleG], [.trebleC], [.cloud, .flag], [.bassF], [.bassC], [.ground, .canyon]])
    expect(levels.dropFirst(7).allSatisfy(\.newLandmarks.isEmpty))
    expect(Landmark.list([.cloud, .flag], .solfege) == "flag Fa and cloud Do")
    // Every new note is counted from a landmark in its own lesson, a few steps away at most.
    for level in levels.prefix(7) {
        for note in level.notes {
            let count = Landmark.nearest(to: note, in: level.clef, from: level.landmarks)!
            expect(abs(count.steps) <= 2 && level.lesson[0].contains(count.landmark.note))
            expect(count.path.first == count.landmark.note && count.path.last == note && count.path.count == abs(count.steps) + 1)
        }
    }
    // Level 6 also counts from the landmark before it, so its lesson shows that one too.
    expect(levels[5].lesson[0].count == levels[5].notes.count + 1 && levels[1].lesson == [levels[1].notes])
    // The lessons for a whole staff say that no note is more than two steps from a landmark, and show every one.
    for level in levels[8...9] {
        expect(level.notes.allSatisfy { abs(Landmark.nearest(to: $0, in: level.clef)!.steps) <= 2 })
        expect(Set(level.notes).isSubset(of: Set(level.lesson.joined())))
    }
    expect(levels[10].lesson[0].filter { $0.accidental != 0 }.allSatisfy(levels[10].notes.contains))
    // Between two landmarks, it counts up from the lower one.
    let e = Landmark.nearest(to: Note(letter: 2, accidental: 0, octave: 4), in: .treble)!
    expect(e.landmark == .middle && e.steps == 2 && e.path.map { $0.name(.solfege) } == ["Do", "Re", "Mi"])
    let down = Landmark.nearest(to: Note(letter: 6, accidental: -1, octave: 4), in: .treble)!
    expect(down.landmark == .trebleC && down.words(.letters) == "one step down from treble C")
}

func earlierLandmarksComeBack() {
    let levels = Level.all
    expect(levels.map(\.review.count) == [0, 1, 2, 3, 1, 2, 3, 0, 0, 0, 0, 0])
    for level in levels {
        // Someone who knows only the new notes can still pass.
        expect(level.reviewQuestions.count <= level.questionCount - level.passCount)
        for _ in 0..<20 {
            var round = Round()
            for _ in 0..<level.questionCount {
                round.ask(level)
                let question = round.exercise.question!
                expect(question.clef == level.displayClef(for: question.note) && question.choices.contains(question.note))
                expect(Set(question.choices.map(\.answerID)).count == question.choices.count && question.choices.count >= 3)
                _ = round.answer("wrong", selected: nil, naming: .letters)
            }
            let earlier = round.notes.map(\.note).enumerated().filter { !level.notes.contains($0.element) }
            expect(earlier.map(\.offset) == level.reviewQuestions && Set(earlier.map(\.element)).count == earlier.count)
            expect(earlier.allSatisfy { level.review.contains($0.element) })
        }
    }
}

func roundsKeepTheNotesTheyAsked() {
    let level = Level.all[0]
    var round = Round()
    expect(round.isRight == nil && round.answer("C", selected: nil, naming: .letters) == nil)
    for index in 0..<level.questionCount {
        round.ask(level)
        let note = round.exercise.question!.note
        expect(round.notes.count == index + 1 && round.isRight == nil && round.selected == nil)
        let text = index == 0 ? "wrong" : note.name(.letters)
        expect(round.answer(text, selected: "x", naming: .letters) == (index != 0))
        expect(round.isRight == (index != 0) && round.selected == "x")
        expect(round.answer(note.name(.letters), selected: nil, naming: .letters) == nil)
    }
    expect(round.exercise.correct == 9)
    expect(round.notes.map(\.id) == Array(0..<10) && round.notes.first?.isRight == false)
}

/// Data written by the first version, exactly as it was saved. It must keep loading.
func savedDataFromTheFirstVersionStillLoads() throws {
    func load<Value: Decodable>(_ json: String) throws -> Value { try JSONDecoder().decode(Value.self, from: Data(json.utf8)) }
    let settings: PracticeSettings = try load(#"{"clef":"bass","naming":"solfege","scale":"bFlatMajor","lowerOctave":2,"upperOctave":3,"letters":[0,4],"multipleChoice":false,"randomOrder":true}"#)
    expect(settings.clef == .bass && settings.naming == .solfege && settings.scale == .bFlatMajor)
    expect(settings.letters == [0, 4] && !settings.multipleChoice)
    let stats: PracticeStats = try load(#"{"sessions":3,"attempts":20,"correct":15,"currentStreak":2,"bestStreak":9,"treble":{"attempts":12,"correct":10},"bass":{"attempts":8,"correct":5}}"#)
    expect(stats.accuracy == 75 && stats.bestStreak == 9 && stats.treble.accuracy == 83)
    let progress: LevelProgress = try load(#"{"bestScores":{"1":9,"2":8},"attempts":{"1":2,"2":1}}"#)
    expect(progress.completedCount == 2 && progress.isUnlocked(Level.all[2]) && !progress.isUnlocked(Level.all[3]))
}

func expect(_ condition: @autoclosure () throws -> Bool, file: StaticString = #file, line: UInt = #line) rethrows {
    let passed = try condition()
    precondition(passed, "Check failed", file: file, line: line)
}

@main
struct CoreChecks {
    static func main() throws {
        scaleSpellingAndOctaves()
        typedAnswersRespectNotation()
        filteredSequentialPracticeAndScoring()
        randomQuestionsHaveUniqueValidChoicesAndDoNotRepeat()
        singleNoteAndEmptySetAreSafe()
        try settingsRoundTrip()
        landmarksMatchBothNamingSystems()
        scalesFollowTheNoteNames()
        noteNamesStartWithWhatIsUsualNearby()
        try statsAccumulateAndPersist()
        try levelsUnlockInOrderAndPreserveBestScore()
        levelQuestionsMatchTheCurriculum()
        positionsAreDescribedWithoutNamingTheNote()
        hintsCountFromTheNearestLandmark()
        lessonsBuildUpLandmarkByLandmark()
        earlierLandmarksComeBack()
        roundsKeepTheNotesTheyAsked()
        try savedDataFromTheFirstVersionStillLoads()
        print("Passed all 18 core checks (including 100 randomized questions and every level).")
    }
}
