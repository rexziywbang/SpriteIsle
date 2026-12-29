import SwiftUI

extension Color {
    static let ink = Color(red: 0.20, green: 0.13, blue: 0.31)
    static let actionBlue = Color(red: 0.14, green: 0.36, blue: 0.98)
}

struct Sunset: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [
                Color(red: 1, green: 0.49, blue: 0.67), Color(red: 1, green: 0.79, blue: 0.73),
                Color(red: 0.97, green: 0.78, blue: 0.91), Color(red: 0.75, green: 0.71, blue: 1)
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
            RadialGradient(colors: [Color(red: 1, green: 0.29, blue: 0.36), .clear],
                           center: UnitPoint(x: 0, y: 0.33), startRadius: 0, endRadius: 340)
            RadialGradient(colors: [.white.opacity(0.44), .clear], center: .trailing,
                           startRadius: 0, endRadius: 330)
        }
    }
}

struct PixelArrow: View {
    let left: Bool

    var body: some View {
        Canvas { context, _ in
            let rows = ["...##", "..#o#", ".#yo#", "#yoo#", "#oor#", ".#or#", "..#r#", "...##"]
            for (row, line) in rows.enumerated() {
                for (col, cell) in line.enumerated() where cell != "." {
                    let fill: Color
                    switch cell {
                    case "y": fill = Color(red: 1, green: 0.79, blue: 0.38)
                    case "o": fill = Color(red: 1, green: 0.42, blue: 0.12)
                    case "r": fill = Color(red: 0.83, green: 0.20, blue: 0.13)
                    default: fill = Color(red: 0.39, green: 0.11, blue: 0.17)
                    }
                    context.fill(Path(CGRect(x: col * 3, y: row * 3, width: 3, height: 3)), with: .color(fill))
                }
            }
        }
        .frame(width: 15, height: 24)
        .scaleEffect(x: left ? 1 : -1, y: 1)
        .frame(width: 50, height: 56)
        .contentShape(Rectangle())
    }
}

struct Glint: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let s = rect.width / 7
        for (y, width) in [1, 1, 3, 7, 3, 1, 1].enumerated() {
            let w = CGFloat(width) * s
            path.addRect(CGRect(x: rect.midX - w / 2, y: CGFloat(y) * s, width: w, height: s))
        }
        return path
    }
}

struct SpriteImage: View {
    let image: CGImage?
    let size: CGFloat

    var body: some View {
        Group {
            if let image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
            } else {
                ProgressView()
            }
        }
        .frame(width: size, height: size)
    }
}
