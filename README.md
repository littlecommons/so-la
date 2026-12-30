# so la

Learn to read sheet music. A small app for iPhone, iPhone Duo and iPad by [little commons](https://littlecommons.org), built with SwiftUI. No dependencies, accounts, ads or tracking, and no network access. Links in settings open in the browser.

The main menu is a line of music: levels, free play, stats and help sit under its four notes like the words of a song. The 12 levels go from middle C through both clefs, the full range of natural notes, sharps and flats, to a mixed final quiz. Level 1 begins with the order of the note names. Every lesson shows the landmarks learned so far and the new one, then counts the new notes from it in steps. After a wrong answer the staff shows the same count, and earlier landmarks come back in later quizzes. 8 of 10 (12 of 15 in the last level) opens the next one. Free play is practice you set up yourself. Stats keep lifetime accuracy, the longest run of right answers, sessions, results per clef and level progress. Help shows nine landmark notes, from cloud C to canyon C. Everything is saved on the device.

## Run it

1. Open `NoteGarden.xcodeproj` in Xcode 27.1 or later. The project, target and folders still have the app's first name.
2. Choose the NoteGarden scheme and a simulator, then run.
3. For your own device, put `DEVELOPMENT_TEAM = ` and your Apple team ID in a new file called `Signing.local.xcconfig`, which git ignores, and use your own bundle identifier.

Requires iOS 17 or later.

## Practice options

- Treble, bass, or a random mix of both clefs.
- C, G, D, F, and B-flat major; A natural minor; or chromatic notes (sharp spellings).
- Octaves 1–6, using scientific pitch numbering (middle C is C4).
- Individual note-letter filters; scale accidentals apply to the selected letters.
- Multiple choice with up to four distinct names, or typed answers.
- A–G or fixed-Do solfège: Do, Re, Mi, Fa, Sol, La, Si. Typed So and Ti also work. The first choice follows the phone's region and language, without asking for location.
- Random pitches without immediate repeats, or ascending order that loops.
- Immediate correction, accuracy, and streak for the current session.
- Preferences saved on the device. Changing settings starts free play over; stats and levels stay.

Answers identify the note name and accidental, not the octave. Type `#` or `b` for accidentals; musical symbols work too. Accidentals are printed explicitly beside the note rather than in a key signature. Both clefs mode selects a clef independently of the chosen pitch, so large octave ranges can introduce many ledger lines. A single-note filter can produce fewer than four answer buttons.

## Look

- Paper, ink and one serif (New York) are shared by every little commons app. Heather, `#d1c4d9` in light and `#3a2f42` in dark, is this app's own color, with plum for what matters most. All colors are in `UI/Theme.swift`.
- Text is lowercase, except other people's names and note names (C, F♯, Do).
- Filled notes are right or done. Open ones are missed or still to come.
- Layouts follow the size of the window and the fold (`UI/ScreenLayout.swift`), never the device.
- `UI/LittleCommonsIntro.swift` is shared by all the apps. Don't change it only here.

## Checks

`sh Scripts/test.sh` checks the music and the exercises: scale spellings, filters, order, answers, scoring, staff positions and saved data. It needs only Swift, not Xcode.

Debug builds can open a screen straight away, for pictures:

```sh
xcrun simctl launch booted com.matiasmoran.sola -skip-intro -screen play -level 4
```

The screens are `levels`, `order`, `intro`, `notes`, `play`, `free`, `stats`, `help` and `settings`. Adding `-done 3` replaces the saved progress with made-up progress. Adding `-naming solfege` or `-naming letters` sets the note names.

The app icon is drawn by `swift Scripts/GenerateIcon.swift`.

## Structure

- `NoteGarden/Core`: notes, exercises, levels, scoring and staff positions, without any interface.
- `NoteGarden/UI`: the screens. `StaffView.swift` draws the staff, `ReadingPage.swift` is the page both free play and the levels use, and `Store.swift` saves everything.
- `Tests/NoteGardenCoreTests`: the checks.

## License

The code is under the [MIT license](LICENSE). You can use, change and share it, including in paid apps.

The name "so la", the app icon, the other apps' logos and the little commons bird are not included, and neither is the icon design drawn by `Scripts/GenerateIcon.swift`. If you publish your own version, give it another name and icon.
