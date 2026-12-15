import SwiftUI

struct HelpView: View {
    struct HelpSection: Identifiable {
        let id = UUID()
        let title: String
        let items: [HelpItem]
    }

    struct HelpItem: Identifiable {
        let id = UUID()
        let question: String
        let answer: String
    }

    let sections: [HelpSection] = [
        HelpSection(title: "CarPlay Browser", items: [
            HelpItem(question: "How do I browse the web on CarPlay?",
                     answer: "Connect your iPhone to CarPlay and open CarTube. The browser opens automatically on the car screen. Use the on-screen keyboard or voice input to enter URLs."),
            HelpItem(question: "Can I watch videos while driving?",
                     answer: "Video playback is restricted while the car is moving. This is for safety. Audio continues playing."),
        ]),
        HelpSection(title: "Casting", items: [
            HelpItem(question: "How do I cast to my TV?",
                     answer: "Make sure your TV and iPhone are on the same Wi-Fi network. Tap the Cast button in the browser or media player and select your device."),
            HelpItem(question: "What cast protocols are supported?",
                     answer: "CarTube supports Chromecast, AirPlay, DLNA, and fcast."),
        ]),
        HelpSection(title: "Photo Slideshow", items: [
            HelpItem(question: "How do I show a photo slideshow on the car screen?",
                     answer: "Go to Photos tab, choose an album, and the slideshow starts automatically on the car screen."),
        ]),
        HelpSection(title: "Parking", items: [
            HelpItem(question: "How does parking location work?",
                     answer: "When you disconnect from CarPlay, your location is automatically saved. Open CarTube on iPhone and tap the parking icon to get directions back."),
        ]),
    ]

    var body: some View {
        List {
            ForEach(sections) { section in
                Section(section.title) {
                    ForEach(section.items) { item in
                        DisclosureGroup(item.question) {
                            Text(item.answer)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding(.vertical, 4)
                        }
                    }
                }
            }
        }
        .navigationTitle("Help")
    }
}
