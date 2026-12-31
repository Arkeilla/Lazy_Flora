import SwiftUI

/// A small settings card in the app's style: soft cream wash, thin ink outline and a dashed
/// "stitched" seam inside the edge. Four simple rows, and it scrolls if the screen is short.
struct SettingsView: View {
    @ObservedObject var music = MusicManager.shared
    @ObservedObject var sfx = SoundEffects.shared
    @Binding var isPresented: Bool
    @AppStorage("showBars") private var showBars = false
    @AppStorage("remindersOn") private var remindersOn = true

    var body: some View {
        ZStack {
            // Dim the screen behind; tap outside the card to close.
            Color.black.opacity(0.18)
                .ignoresSafeArea()
                .onTapGesture { close() }

            VStack(spacing: 10) {
                // Title row
                HStack {
                    Text("Settings")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.ink)
                    Spacer()
                    Button(action: close) {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(Palette.ink)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(sv(0xF9E8EA)))
                            .overlay(Circle().stroke(Palette.rose, lineWidth: 1.8))
                    }
                    .buttonStyle(SettingsPressStyle())
                    .clickSound()
                    .accessibilityLabel("Close settings")
                }

                // The rows scroll, so the card can stay small.
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        VolumeRow(title: "Music", volume: $music.volume,
                                  onToggleMute: { music.toggleMute() })

                        VolumeRow(title: "Sound effects", volume: $sfx.volume,
                                  onToggleMute: { sfx.toggleMute() },
                                  onSliderReleased: { sfx.playTap() })   // preview the new volume

                        SeamLine()

                        SwitchRow(title: "Water & growth bars", isOn: $showBars)

                        SwitchRow(title: "Reminders", isOn: $remindersOn)
                            .onChange(of: remindersOn) { on in
                                if !on { Reminders.cancelAll() }   // turning it off clears scheduled ones
                            }
                    }
                    .padding(.vertical, 3)
                    .padding(.horizontal, 4)   // room for the outlines, which the scroll area would otherwise clip
                }
            }
            .padding(18)
            .frame(maxWidth: 320, maxHeight: 400)
            .fixedSize(horizontal: false, vertical: true)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(LinearGradient(colors: [Color.white, sv(0xFFFEFC)], startPoint: .top, endPoint: .bottom))
            )
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(Palette.ink.opacity(0.85), lineWidth: 2))
            .shadow(color: Palette.ink.opacity(0.14), radius: 12, y: 4)
            .padding(.horizontal, 28)
        }
    }

    private func close() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            isPresented = false
        }
    }
}

// MARK: - Small pieces

// Colours as a function, so it can't clash with other files.
private func sv(_ hex: UInt32) -> Color {
    Color(red: Double((hex >> 16) & 0xFF) / 255,
          green: Double((hex >> 8) & 0xFF) / 255,
          blue: Double(hex & 0xFF) / 255)
}

/// A dashed divider.
private struct SeamLine: View {
    var body: some View {
        Line()
            .stroke(Palette.sage.opacity(0.5),
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [4, 5]))
            .frame(height: 1.5)
    }
}

private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return p
    }
}

/// A title on the left and an on/off switch on the right.
private struct SwitchRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(Palette.ink)
            Spacer(minLength: 8)
            PatchSwitch(isOn: $isOn)
        }
    }
}

/// A sage pill with a round knob.
private struct PatchSwitch: View {
    @Binding var isOn: Bool

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) { isOn.toggle() }
        } label: {
            ZStack {
                Capsule().fill(isOn ? Palette.sage : sv(0xE9E2D8))
                Capsule().stroke(Palette.ink.opacity(0.85), lineWidth: 2)
                Circle()
                    .fill(Color.white)
                    .overlay(Circle().stroke(Palette.ink.opacity(0.85), lineWidth: 1.8))
                    .frame(width: 22, height: 22)
                    .offset(x: isOn ? 9 : -9)
            }
            .frame(width: 48, height: 30)
        }
        .buttonStyle(SettingsPressStyle())
        .clickSound()
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

/// Title and percentage on one line, then a small speaker button and the slider.
private struct VolumeRow: View {
    let title: String
    @Binding var volume: Float
    let onToggleMute: () -> Void
    var onSliderReleased: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.ink)
                Spacer()
                Text(volume == 0 ? "Muted" : "\(Int((volume * 100).rounded()))%")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(volume == 0 ? sv(0xC98A93) : sv(0x5E8A52))
            }

            HStack(spacing: 10) {
                // Tap to mute / unmute
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { onToggleMute() }
                } label: {
                    Image(systemName: speakerIcon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(volume == 0 ? sv(0xC98A93) : sv(0x5E8A52))
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(Color.white))
                        .overlay(Circle().stroke(Palette.ink.opacity(0.85), lineWidth: 1.8))
                }
                .buttonStyle(SettingsPressStyle())
                .clickSound()
                .accessibilityLabel(volume == 0 ? "Unmute \(title)" : "Mute \(title)")

                // Drag all the way left to mute
                SoftSlider(value: $volume, onRelease: onSliderReleased)
                    .accessibilityLabel("\(title) volume")
            }
        }
    }

    private var speakerIcon: String {
        switch volume {
        case 0:          return "speaker.slash.fill"
        case ..<0.34:    return "speaker.wave.1.fill"
        case ..<0.67:    return "speaker.wave.2.fill"
        default:         return "speaker.wave.3.fill"
        }
    }
}

/// Themed slider: sage fill, dusty-rose knob, ink outline.
/// Snaps to 0 (muted) near the left edge.
struct SoftSlider: View {
    @Binding var value: Float   // 0...1
    var onRelease: (() -> Void)? = nil

    private let trackHeight: CGFloat = 12
    private let thumbSize: CGFloat = 26

    var body: some View {
        GeometryReader { geo in
            let usable = max(geo.size.width - thumbSize, 1)
            let x = CGFloat(value) * usable

            ZStack(alignment: .leading) {
                // Empty track
                Capsule()
                    .fill(Color.white.opacity(0.9))
                    .frame(height: trackHeight)
                // Filled part
                Capsule()
                    .fill(Palette.sage)
                    .frame(width: x + thumbSize / 2, height: trackHeight)
                // Outline on top so it stays crisp
                Capsule()
                    .stroke(Palette.ink.opacity(0.85), lineWidth: 2)
                    .frame(height: trackHeight)
                // Knob
                Circle()
                    .fill(Palette.rose)
                    .overlay(Circle().stroke(Palette.ink.opacity(0.85), lineWidth: 2))
                    .overlay(Circle().fill(Color.white.opacity(0.6)).frame(width: 7, height: 7).offset(x: -4, y: -4))
                    .frame(width: thumbSize, height: thumbSize)
                    .offset(x: x)
            }
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())   // whole area is draggable/tappable
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        let raw = (drag.location.x - thumbSize / 2) / usable
                        var newValue = Float(min(max(raw, 0), 1))
                        if newValue < 0.03 { newValue = 0 }   // snap to mute
                        value = newValue
                    }
                    .onEnded { _ in onRelease?() }
            )
        }
        .frame(height: thumbSize)
        .accessibilityElement()
        .accessibilityValue(value == 0 ? "Muted" : "\(Int((value * 100).rounded())) percent")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(value + 0.1, 1)
            case .decrement: value = max(value - 0.1, 0)
            @unknown default: break
            }
        }
    }
}

#Preview {
    SettingsView(isPresented: .constant(true))
}

