// Examples/PasswordStrengthView.swift
// Drop this file into your app target (not the ZxcvbnSwift target).
// It has no external dependencies beyond ZxcvbnSwift + SwiftUI.

import SwiftUI
import ZxcvbnSwift

// MARK: - Main view

public struct PasswordStrengthView: View {

    @State private var password: String = ""
    @State private var isVisible: Bool  = false

    /// Optional context words that penalise obvious substitutions.
    /// E.g. pass your app name, the user's display name, their email prefix, etc.
    public var userInputs: [String] = []

    private var result: ZxcvbnResult {
        Zxcvbn.shared.evaluate(password, userInputs: userInputs)
    }

    public init(userInputs: [String] = []) {
        self.userInputs = userInputs
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {

            // MARK: Password field
            HStack {
                Group {
                    if isVisible {
                        TextField("Password", text: $password)
                    } else {
                        SecureField("Password", text: $password)
                    }
                }
                .textContentType(.newPassword)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)

                Button {
                    isVisible.toggle()
                } label: {
                    Image(systemName: isVisible ? "eye.slash" : "eye")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 10))

            if !password.isEmpty {

                // MARK: Strength bar
                StrengthBarView(score: result.score)

                // MARK: Score label + crack time
                HStack {
                    Text(scoreLabel(result.score))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(scoreColor(result.score))

                    Spacer()

                    Text(result.crackTimesDisplay.offlineSlowHash)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                // MARK: Feedback
                if let warning = result.feedback.warning {
                    Label(warning, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }

                ForEach(result.feedback.suggestions, id: \.self) { suggestion in
                    Label(suggestion, systemImage: "lightbulb.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: password)
        .animation(.easeInOut(duration: 0.2), value: result.score)
    }

    // MARK: - Helpers

    private func scoreLabel(_ score: Int) -> String {
        switch score {
        case 0: return "Very weak"
        case 1: return "Weak"
        case 2: return "Fair"
        case 3: return "Strong"
        default: return "Very strong"
        }
    }

    private func scoreColor(_ score: Int) -> Color {
        switch score {
        case 0: return .red
        case 1: return .orange
        case 2: return .yellow
        case 3: return .green
        default: return Color(red: 0, green: 0.7, blue: 0.3)
        }
    }
}

// MARK: - Strength bar

private struct StrengthBarView: View {
    let score: Int   // 0–4

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(.quaternary)
                    .frame(height: 6)

                RoundedRectangle(cornerRadius: 3)
                    .fill(barColor)
                    .frame(width: filledWidth(total: geo.size.width), height: 6)
                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: score)
            }
        }
        .frame(height: 6)
    }

    private var barColor: Color {
        switch score {
        case 0: return .red
        case 1: return .orange
        case 2: return .yellow
        case 3: return .green
        default: return Color(red: 0, green: 0.7, blue: 0.3)
        }
    }

    private func filledWidth(total: CGFloat) -> CGFloat {
        let fraction = CGFloat(score + 1) / 5.0
        return total * fraction
    }
}

// MARK: - Preview

#Preview {
    VStack(spacing: 32) {
        PasswordStrengthView(userInputs: ["alice", "myapp"])
            .padding()

        // Static previews for each score tier
        ForEach(["123456", "password1", "Tr0ub4dor", "correct horse battery"], id: \.self) { pw in
            let r = Zxcvbn.shared.evaluate(pw)
            HStack {
                Text(pw).font(.caption.monospaced())
                Spacer()
                Text("Score \(r.score)").font(.caption).foregroundStyle(.secondary)
            }
            .padding(.horizontal)
        }
    }
}
