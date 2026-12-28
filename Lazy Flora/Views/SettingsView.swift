import SwiftUI

/// A soft paper card that pops up over the current screen.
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

            VStack(alignment: .leading, spacing: 22) {
                // Title row
                HStack {
                    Text("Settings")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.ink)
                    Spacer()
                    Button(action: close) {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(Palette.ink)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(Palette.paperDeep))
                    }
                    .buttonStyle(SettingsPressStyle())
                    .clickSound()
                    .accessibilityLabel("Close settings")
                }

                VolumeRow(
                    title: "Music",
                    volume: $music.volume,
                    onToggleMute: { music.toggleMute() }
                )

                // Soft divider between the two rows
                Capsule()
                    .fill(Palette.paperDeep)
                    .frame(height: 2)

                VolumeRow(
                    title: "Sound effects",
                    volume: $sfx.volume,
                    onToggleMute: { sfx.toggleMute() },
                    onSliderReleased: { sfx.playTap() }   // preview the new volume when you let go
                )

                // Soft divider, then the switch for the water and growth bars
                Capsule()
                    .fill(Palette.paperDeep)
                    .frame(height: 2)

                Toggle(isOn: $showBars) {
                    Text("Water & growth bars")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundColor(Palette.ink)
                }
                .toggleStyle(SwitchToggleStyle(tint: Palette.sage))

                // Reminders: the "your plant is thirsty" notifications
                Toggle(isOn: $remindersOn) {
                    Text("Reminders")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundColor(Palette.ink)
                }
                .toggleStyle(SwitchToggleStyle(tint: Palette.sage))
                .onChange(of: remindersOn) { on in
                    if !on { Reminders.cancelAll() }   // turning it off clears anything already scheduled
                }
            }
            .padding(24)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Palette.paper))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(Palette.ink.opacity(0.85), lineWidth: 2))
            .shadow(color: Palette.ink.opacity(0.12), radius: 14, y: 4)
            .padding(.horizontal, 32)
            .frame(maxWidth: 480)   // keeps the card a nice size in a wide Mac window
        }
    }

    private func close() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            isPresented = false
        }
    }
}

/// One labelled row: title + percentage, mute button, slider.
private struct VolumeRow: View {
    let title: String
    @Binding var volume: Float
    let onToggleMute: () -> Void
    var onSliderReleased: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundColor(Palette.ink)
                Spacer()
                Text(volume == 0 ? "Muted" : "\(Int((volume * 100).rounded()))%")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(volume == 0 ? Palette.rose : Palette.sageDark)
            }

            HStack(spacing: 14) {
                // Tap to mute / unmute
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { onToggleMute() }
                } label: {
                    Image(systemName: speakerIcon)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(volume == 0 ? Palette.rose : Palette.sageDark)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Palette.paper))
                        .overlay(Circle().stroke(Palette.ink.opacity(0.85), lineWidth: 2))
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

    private let trackHeight: CGFloat = 14
    private let thumbSize: CGFloat = 30

    var body: some View {
        GeometryReader { geo in
            let usable = max(geo.size.width - thumbSize, 1)
            let x = CGFloat(value) * usable

            ZStack(alignment: .leading) {
                // Empty track
                Capsule()
                    .fill(Palette.paperDeep)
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
