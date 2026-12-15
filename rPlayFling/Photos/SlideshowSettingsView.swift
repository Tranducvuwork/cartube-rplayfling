import SwiftUI

struct SlideshowSettingsView: View {
    @AppStorage("rPlayFling.slideshow.interval") private var interval: Double = 5.0
    @AppStorage("rPlayFling.slideshow.transition") private var transition: String = "fade"
    @AppStorage("rPlayFling.slideshow.shuffle") private var shuffle: Bool = false
    @AppStorage("rPlayFling.slideshow.repeat") private var repeatSlideshow: Bool = true
    @Environment(\.dismiss) private var dismiss

    let transitions = ["fade", "slide", "zoom", "none"]

    var body: some View {
        NavigationView {
            Form {
                Section("Timing") {
                    HStack {
                        Text("Photo interval")
                        Spacer()
                        Text("\(Int(interval))s")
                            .foregroundColor(.secondary)
                    }
                    Slider(value: $interval, in: 2...30, step: 1)
                }
                Section("Transition") {
                    Picker("Transition", selection: $transition) {
                        ForEach(transitions, id: \.self) { t in
                            Text(t.capitalized).tag(t)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section("Playback") {
                    Toggle("Shuffle", isOn: $shuffle)
                    Toggle("Repeat", isOn: $repeatSlideshow)
                }
            }
            .navigationTitle("Slideshow Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct SlideStageView: View {
    let images: [UIImage]
    @AppStorage("rPlayFling.slideshow.interval") private var interval: Double = 5.0
    @AppStorage("rPlayFling.slideshow.shuffle") private var shuffle: Bool = false

    @State private var currentIndex = 0
    @State private var timer: Timer?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if !images.isEmpty {
                Image(uiImage: images[currentIndex])
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .transition(.opacity.animation(.easeInOut(duration: 0.5)))
                    .id(currentIndex)
            }
        }
        .onAppear { startSlideshow() }
        .onDisappear { stopSlideshow() }
    }

    private func startSlideshow() {
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in
            withAnimation {
                if shuffle {
                    currentIndex = Int.random(in: 0..<images.count)
                } else {
                    currentIndex = (currentIndex + 1) % images.count
                }
            }
        }
    }

    private func stopSlideshow() {
        timer?.invalidate()
        timer = nil
    }
}
