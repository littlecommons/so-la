import SwiftUI

/// The other little commons apps. To add one, add a line here and its icon as "logo-<name>" in Assets.
struct SiblingApp: Identifiable {
    let name: String
    let about: String
    let page: String
    let logo: String
    /// The picture has its rounded corners already.
    var isRounded = false

    var id: String { name }
    var url: URL { URL(string: "https://littlecommons.org/\(page)/")! }

    static let all = [
        SiblingApp(name: "demora", about: "makes changes to your screen-time rules wait", page: "demora", logo: "logo-demora", isRounded: true),
        SiblingApp(name: "roce", about: "a racing game where the walls make you faster", page: "roce", logo: "logo-roce"),
        SiblingApp(name: "ladera", about: "a coffee guide to follow while you pour", page: "ladera", logo: "logo-ladera"),
        SiblingApp(name: "dian", about: "a paper-like journal for your days", page: "dian", logo: "logo-dian", isRounded: true),
        SiblingApp(name: "abcdash", about: "how fast can you type the alphabet?", page: "abcdash", logo: "logo-abcdash"),
        SiblingApp(name: "dot remote", about: "your coffee scale on one calm screen", page: "dot-remote", logo: "logo-dot-remote"),
        SiblingApp(name: "pinza", about: "keeps track of your clothes and what needs a wash", page: "pinza", logo: "logo-pinza"),
    ]
}

struct SiblingAppLink: View {
    let app: SiblingApp

    var body: some View {
        Link(destination: app.url) {
            HStack(spacing: 14) {
                Image(app.logo).resizable().interpolation(.high)
                    .frame(width: 48, height: 48)
                    .clipShape(.rect(cornerRadius: app.isRounded ? 0 : 11, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(app.name).foregroundStyle(Theme.accent)
                    Text(app.about).font(.footnote).foregroundStyle(Theme.soft)
                }
                .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .contentShape(.rect)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(app.name), \(app.about)")
        .accessibilityAddTraits(.isLink)
        .accessibilityHint("opens the browser")
    }
}
