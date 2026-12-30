import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .headline) private var bird = 16
    @State var settings: PracticeSettings
    let onSave: (PracticeSettings) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        Picker("note names", selection: $settings.naming) {
                            ForEach(Naming.allCases) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    } header: { header("note names") } footer: {
                        footer("used everywhere. Do–Re–Mi is fixed Do, so Do is always C.")
                    }

                    Section {
                        Picker("clef", selection: $settings.clef) {
                            ForEach(Clef.allCases) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        Picker("scale", selection: $settings.scale) {
                            ForEach(Scale.allCases) { Text($0.title(settings.naming)).tag($0) }
                        }
                        Stepper("lowest octave: \(settings.lowerOctave)", value: $settings.lowerOctave, in: 1...settings.upperOctave)
                        Stepper("highest octave: \(settings.upperOctave)", value: $settings.upperOctave, in: settings.lowerOctave...6)
                    } header: { header("free play") } footer: {
                        footer("middle \(name(0)) is \(name(0))4. sharps and flats are shown beside each note. wide ranges need many ledger lines.")
                    }

                    Section {
                        if typeSize.isAccessibilitySize {
                            ForEach(0..<7, id: \.self) { letter in Toggle(name(letter), isOn: isOn(letter)) }
                        } else {
                            HStack(spacing: 0) {
                                ForEach(0..<7, id: \.self) { letter in LetterHead(name: name(letter), isOn: isOn(letter)) }
                            }
                        }
                        if !settings.isValid { Text("choose at least one note.").foregroundStyle(Theme.accent) }
                    } header: { header("notes to practice") } footer: {
                        footer("\(settings.notes.count) notes in free play now.")
                    }

                    Section {
                        Toggle("multiple choice", isOn: $settings.multipleChoice)
                        Toggle("random order", isOn: $settings.randomOrder)
                    } footer: {
                        footer("turn off multiple choice to type your answers. turn off random order to go from low to high.")
                    }

                    Section {
                        Button("restore defaults") { settings = PracticeSettings(naming: .usual()) }
                    } footer: {
                        footer("a change starts free play over with a fresh set of notes. your stats and levels stay.")
                    }

                    Section {
                        ForEach(SiblingApp.all) { SiblingAppLink(app: $0) }
                        Link(destination: URL(string: "https://littlecommons.org")!) {
                            HStack(spacing: 6) {
                                Text("little commons website")
                                Image(systemName: "arrow.up.right").imageScale(.small).accessibilityHidden(true)
                            }
                            .foregroundStyle(Theme.accent)
                        }
                        .accessibilityHint("opens the browser")
                    } header: {
                        HStack(spacing: 8) {
                            LittleCommonsBird()
                                .stroke(Theme.ink, style: StrokeStyle(lineWidth: bird * LittleCommonsBird.line, lineCap: .round, lineJoin: .round))
                                .frame(width: bird * LittleCommonsBird.aspect, height: bird)
                                .accessibilityHidden(true)
                            header("also by little commons")
                        }
                    } footer: {
                        footer("no accounts, no ads, no tracking. everything stays on this device.")
                    }

                    Section {
                        HStack(spacing: 20) {
                            RoundLink(title: "contact", image: "envelope", address: "mailto:hello@littlecommons.org?subject=so%20la", hint: "writes an email")
                            RoundLink(title: "source code", image: "chevron.left.forwardslash.chevron.right", address: "https://github.com/littlecommons/so-la", hint: "opens the browser")
                            RoundLink(title: "privacy policy", image: "hand.raised", address: "https://littlecommons.org/so-la/privacy", hint: "opens the browser")
                        }
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                    }
                }
                .listRowBackground(Theme.field.opacity(0.4))
            }
            .scrollContentBackground(.hidden)
            .paperPage("settings")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("done") { onSave(settings); dismiss() }.disabled(!settings.isValid)
                }
            }
        }
        .fontDesign(.serif)
        .tint(Theme.accent)
    }

    private func name(_ letter: Int) -> String { Note(letter: letter, accidental: 0, octave: 4).name(settings.naming) }

    private func isOn(_ letter: Int) -> Binding<Bool> {
        Binding {
            settings.letters.contains(letter)
        } set: { isOn in
            if isOn { settings.letters.insert(letter) } else { settings.letters.remove(letter) }
        }
    }

    private func header(_ text: String) -> some View {
        Text(text).font(.headline).fontDesign(.serif).foregroundStyle(Theme.ink).textCase(nil)
    }

    private func footer(_ text: String) -> some View {
        Text(text).fontDesign(.serif).foregroundStyle(Theme.soft)
    }
}

/// A note that can be left out of practice: filled when it is in, open when it is not.
private struct LetterHead: View {
    let name: String
    @Binding var isOn: Bool

    var body: some View {
        Button { isOn.toggle() } label: {
            Text(name)
                .font(.body.weight(.medium)).lineLimit(1).minimumScaleFactor(0.6)
                .foregroundStyle(isOn ? Theme.paper : Theme.ink)
                .frame(width: 44, height: 34)
                .background {
                    if isOn { Notehead().fill(Theme.accent) } else { Notehead().stroke(Theme.soft, lineWidth: 1.5) }
                }
                .frame(maxWidth: .infinity, minHeight: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(isOn ? "on" : "off")
    }
}

/// A link that only shows its icon, in a circle. VoiceOver reads the name, and holding it shows it large.
private struct RoundLink: View {
    let title: String
    let image: String
    let address: String
    let hint: String

    var body: some View {
        Link(destination: URL(string: address)!) {
            Label(title, systemImage: image)
                .labelStyle(.iconOnly)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Theme.ink)
                .frame(width: 60, height: 60)
                .background(Theme.field.opacity(0.4), in: .circle)
                .contentShape(.circle)
        }
        // Each circle is its own button, not the whole row.
        .buttonStyle(.borderless)
        .accessibilityHint(hint)
        .accessibilityShowsLargeContentViewer()
    }
}
