import SwiftUI

struct CarTubeLoginView: View {
    @StateObject private var license = CarTubeLicense.shared
    @State private var keyInput = ""
    @State private var errorMessage: String?
    @State private var activating = false

    var body: some View {
        ZStack {
            // Same warm palette as the Android CtLoginActivity.
            LinearGradient(
                colors: [Color(hex: 0xFFF8EF), Color(hex: 0xF6EBDD)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    Image("Logo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 112, height: 112)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .padding(.bottom, 14)

                    Text("CarTube")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(Color(hex: 0x1D1714))

                    Text("Nhập key để kích hoạt ứng dụng")
                        .font(.system(size: 15))
                        .foregroundColor(Color(hex: 0x7B5D50))
                        .padding(.top, 6)
                        .padding(.bottom, 22)

                    VStack(spacing: 14) {
                        TextField("", text: $keyInput,
                                  prompt: Text("CT-XXXX-XXXX-XXXX").foregroundColor(Color(hex: 0x9D8A80)))
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .multilineTextAlignment(.center)
                            .font(.system(size: 18, design: .monospaced))
                            .foregroundColor(Color(hex: 0x221A17))
                            .padding(15)
                            .background(Color(hex: 0xFFFDF9))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(hex: 0xE8CDBD), lineWidth: 1))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .onChange(of: keyInput) { old, new in
                                if new.count >= old.count { formatKey() }
                            }

                        Button(action: activateKey) {
                            ZStack {
                                if activating {
                                    ProgressView().tint(.white)
                                } else {
                                    Text("Kích hoạt")
                                        .font(.system(size: 17, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .background(
                                LinearGradient(colors: [Color(hex: 0xC81910), Color(hex: 0xF2A93B)],
                                               startPoint: .leading, endPoint: .trailing)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .disabled(activating || keyInput.count < 14)

                        if let err = errorMessage {
                            Text(err)
                                .font(.system(size: 14))
                                .foregroundColor(Color(hex: 0xB3261E))
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(18)
                    .background(Color(hex: 0xFFFCF6))
                    .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color(hex: 0xEAD2C1), lineWidth: 1))
                    .clipShape(RoundedRectangle(cornerRadius: 24))

                    Text("Máy: \(license.deviceID)")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(Color(hex: 0x9A8174))
                        .multilineTextAlignment(.center)
                        .textSelection(.enabled)
                        .padding(.top, 18)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 28)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .safeAreaPadding(.top, 40)
        }
        .preferredColorScheme(.light)
    }

    private func activateKey() {
        errorMessage = nil
        activating = true
        Task {
            do {
                try await license.activate(key: keyInput)
            } catch {
                errorMessage = error.localizedDescription
            }
            activating = false
        }
    }

    private func formatKey() {
        // Auto-insert dashes: CT-XXXX-XXXX-XXXX
        let letters = keyInput.uppercased().filter { $0.isLetter || $0.isNumber }
        // A lone "C" is the start of typing the "CT" prefix, not part of the key body.
        if letters.isEmpty || letters == "C" {
            if keyInput != letters { keyInput = letters }
            return
        }
        var raw = Substring(letters)
        if raw.hasPrefix("CT") { raw = raw.dropFirst(2) }
        raw = raw.prefix(12)
        var chunks: [String] = []
        var idx = raw.startIndex
        while idx < raw.endIndex {
            let end = raw.index(idx, offsetBy: 4, limitedBy: raw.endIndex) ?? raw.endIndex
            chunks.append(String(raw[idx..<end]))
            idx = end
        }
        let formatted = "CT-" + chunks.joined(separator: "-")
        if formatted != keyInput { keyInput = formatted }
    }
}

// MARK: - Gate wrapper

struct LicenseGate<Content: View>: View {
    @StateObject private var license = CarTubeLicense.shared
    @ViewBuilder let content: () -> Content

    var body: some View {
        if license.isActivated {
            content()
        } else {
            CarTubeLoginView()
        }
    }
}

extension Color {
    /// 0xRRGGBB literal, used to share exact hex values with the Android app.
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}
