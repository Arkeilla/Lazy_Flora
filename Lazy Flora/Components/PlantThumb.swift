import SwiftUI

/// A small picture of a fully grown plant (in its pot, in the game's own art), centred.
///
/// Why this exists: every plant picture (`strawberry_4`, ...) is drawn on the same big canvas as
/// the pot, so the plant sits in the upper part with empty space (where the pot goes) below it.
/// Shown as-is in a small box, the plant looks off-centre. Here we know where each plant's
/// outline is inside its picture (measured from the art), so we scale and shift the picture
/// until that outline sits exactly in the middle of the box.
struct PlantThumb: View {
    let id: String
    var silhouette: Bool = false
    var size: CGSize = CGSize(width: 110, height: 120)

    // The picture's size in pixels (all plant pictures share it) and where each plant's
    // visible outline sits, as fractions of the picture: left, top, right, bottom.
    private static let canvas = CGSize(width: 1560, height: 1720)
    private static let outlines: [String: [CGFloat]] = [
        "strawberry": [0.2038, 0.2105, 0.8147, 0.6831],
        "tomato":     [0.2244, 0.1465, 0.7750, 0.6256],
        "basil":      [0.2205, 0.2413, 0.7763, 0.6436],
        "sunflower":  [0.2083, 0.0936, 0.8013, 0.6250],
        "cactus":     [0.3038, 0.1262, 0.7353, 0.6302]
    ]

    var body: some View {
        let o = Self.outlines[id] ?? [0.2, 0.1, 0.8, 0.65]
        let outlineW = (o[2] - o[0]) * Self.canvas.width
        let outlineH = (o[3] - o[1]) * Self.canvas.height
        // Biggest scale at which the outline still fits the box (a little breathing room).
        let s = min(size.width / outlineW, size.height / outlineH) * 0.94
        let w = Self.canvas.width * s
        let h = Self.canvas.height * s
        // Shift so the middle of the outline lands on the middle of the box.
        let dx = (0.5 - (o[0] + o[2]) / 2) * w
        let dy = (0.5 - (o[1] + o[3]) / 2) * h

        // Normal: the finished plant in its pot, already cropped square (see the Icons art).
        if !silhouette {
            return AnyView(
                Image("\(id)_icon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: min(size.width, size.height), height: min(size.width, size.height))
                    .frame(width: size.width, height: size.height)
            )
        }

        // Mystery seed: a flat silhouette of just the plant, centred on its outline.
        return AnyView(Image("\(id)_4")
            .resizable()
            .renderingMode(silhouette ? .template : .original)
            .foregroundColor(Color(red: 0xD9 / 255, green: 0xC2 / 255, blue: 0xC6 / 255))
            .frame(width: w, height: h)
            .offset(x: dx, y: dy)
            .frame(width: size.width, height: size.height))
    }
}

