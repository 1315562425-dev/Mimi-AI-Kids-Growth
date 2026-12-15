import SwiftUI

/// 温暖、现代、富有家庭感的原生 iOS 设计规范
enum MimiTheme {
    // 品牌主色：温暖蜜桃珊瑚 + 柔和鼠尾草绿 + 奶油暖底
    static let primary = Color(red: 0.93, green: 0.48, blue: 0.36)       // 暖珊瑚橙
    static let secondary = Color(red: 0.36, green: 0.67, blue: 0.56)     // 柔和鼠尾草绿
    static let accentGold = Color(red: 0.92, green: 0.70, blue: 0.30)    // 温暖琥珀金
    static let softBlue = Color(red: 0.35, green: 0.60, blue: 0.85)      // 晴空蓝
    static let softPurple = Color(red: 0.58, green: 0.48, blue: 0.80)    // 薰衣草紫

    static let background = Color(uiColor: .systemGroupedBackground)
    static let cardBackground = Color(uiColor: .secondarySystemGroupedBackground)
    static let subtleFill = Color(uiColor: .tertiarySystemGroupedBackground)

    static let cornerRadiusLarge: CGFloat = 20
    static let cornerRadiusMedium: CGFloat = 14
    static let cornerRadiusSmall: CGFloat = 10
    static let cardPadding: CGFloat = 16
}

struct MimiCardModifier: ViewModifier {
    var padding: CGFloat = MimiTheme.cardPadding

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(MimiTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: MimiTheme.cornerRadiusLarge, style: .continuous))
            .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 2)
    }
}

extension View {
    func mimiCard(padding: CGFloat = MimiTheme.cardPadding) -> some View {
        modifier(MimiCardModifier(padding: padding))
    }
}

struct MimiEmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(MimiTheme.primary.opacity(0.85))
            Text(title)
                .font(.headline)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(MimiTheme.primary)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }
}

struct MimiSectionHeader: View {
    let title: String
    let icon: String
    var tint: Color = MimiTheme.primary
    var trailingText: String?
    var onTrailingTap: (() -> Void)?

    var body: some View {
        HStack {
            Label {
                Text(title)
                    .font(.headline)
            } icon: {
                Image(systemName: icon)
                    .foregroundStyle(tint)
            }
            Spacer()
            if let trailingText, let onTrailingTap {
                Button(trailingText, action: onTrailingTap)
                    .font(.subheadline)
                    .foregroundStyle(MimiTheme.primary)
            }
        }
    }
}
