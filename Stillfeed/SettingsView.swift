import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var settings: InstagramSettings
    @EnvironmentObject private var instagram: InstagramWebController
    @Environment(\.dismiss) private var dismiss
    @State private var confirmSignOut = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Nur Accounts, denen ich folge", isOn: $settings.followingFeed)
                    Toggle("Werbung und Vorschläge ausblenden", isOn: $settings.hideSuggested)
                    Toggle("Storys ausblenden", isOn: $settings.hideStories)
                    Toggle("Kommentare ausblenden", isOn: $settings.hideComments)
                    Toggle("Startseite leer lassen", isOn: $settings.hideFeed)
                    Toggle("Nur Nachrichten", isOn: $settings.dmsOnly)
                    Toggle("Graustufen", isOn: $settings.grayscale)
                } header: {
                    Text("Instagram")
                } footer: {
                    Text("Reels und Explore sind immer gesperrt. Ein Reel, das dir jemand schickt, spielt, aber Weiterwischen zum nächsten geht nicht.")
                }

                Section {
                    Button("Instagram neu laden") {
                        instagram.reload()
                        dismiss()
                    }
                    Button("Von Instagram abmelden", role: .destructive) {
                        confirmSignOut = true
                    }
                } footer: {
                    Text("Deine Anmeldung und alle Einstellungen bleiben auf diesem iPhone. Stillfeed hat keinen Server und sammelt keine Daten.")
                }
            }
            .navigationTitle("Einstellungen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
            .confirmationDialog("Von Instagram abmelden?", isPresented: $confirmSignOut, titleVisibility: .visible) {
                Button("Abmelden", role: .destructive) {
                    Task {
                        await instagram.signOut()
                        dismiss()
                    }
                }
            } message: {
                Text("Die Anmeldedaten von Instagram werden aus Stillfeed gelöscht.")
            }
        }
    }
}
