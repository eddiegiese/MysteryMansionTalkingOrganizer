import SwiftUI

@main
struct MysteryMansionApp: App {
    @State private var model = OrganizerModel(announcer: Announcer())

    var body: some Scene {
        WindowGroup {
            OrganizerView(model: model)
        }
    }
}
