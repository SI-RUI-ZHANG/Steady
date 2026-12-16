import SwiftUI

struct Installer: View {
    let chinese: Bool

    var body: some View {
        ZStack {
            Color(white: 0.12)
            ForEach([132, 428], id: \.self) { x in
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color(white: 0.66))
                    .frame(width: x == 132 ? 94 : 114, height: 23)
                    .position(x: CGFloat(x), y: 197)
            }
            Text(chinese ? "将 Steady 拖到「应用程序」" : "Drag Steady to Applications")
                .font(.system(size: 23, weight: .semibold))
                .foregroundStyle(Color(white: 0.93))
                .position(x: 280, y: 46)
            Path { path in
                path.move(to: CGPoint(x: 213, y: 132))
                path.addLine(to: CGPoint(x: 252, y: 132))
                path.addCurve(to: CGPoint(x: 266, y: 132), control1: CGPoint(x: 258, y: 132), control2: CGPoint(x: 259, y: 116))
                path.addCurve(to: CGPoint(x: 281, y: 132), control1: CGPoint(x: 272, y: 150), control2: CGPoint(x: 276, y: 132))
                path.addLine(to: CGPoint(x: 347, y: 132))
                path.move(to: CGPoint(x: 337, y: 122))
                path.addLine(to: CGPoint(x: 347, y: 132))
                path.addLine(to: CGPoint(x: 337, y: 142))
            }
            .stroke(Color(white: 0.65), style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
            VStack(spacing: 5) {
                Text(chinese ? "安装后，从「应用程序」打开 Steady。" : "Open Steady from Applications.")
                HStack(spacing: 5) {
                    Text(chinese ? "点击菜单栏中的" : "Click")
                    Image(systemName: "waveform.path.ecg").fontWeight(.semibold)
                    Text(chinese ? "图标。" : "in the menu bar.")
                }
            }
            .font(.system(size: 14))
            .foregroundStyle(Color(white: 0.73))
            .position(x: 280, y: 251)
        }
        .frame(width: 560, height: 296)
        .environment(\.colorScheme, .dark)
    }
}

for lang in ["en", "zh"] {
    let renderer = ImageRenderer(content: Installer(chinese: lang == "zh"))
    for scale in [1, 2] {
        renderer.scale = CGFloat(scale)
        let bitmap = NSBitmapImageRep(cgImage: renderer.cgImage!)
        bitmap.size = NSSize(width: 560, height: 296)
        let file = lang + (scale == 1 ? ".png" : "@2x.png")
        let url = URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent(file)
        try bitmap.representation(using: .png, properties: [:])!.write(to: url)
    }
}
