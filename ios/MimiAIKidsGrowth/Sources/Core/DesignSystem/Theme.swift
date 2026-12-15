import SwiftUI
import UIKit

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b, a: UInt64
        switch cleaned.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }

    static func adaptive(lightHex: String, darkHex: String) -> Color {
        Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(Color(hex: darkHex)) : UIColor(Color(hex: lightHex))
        })
    }
}

/// 温暖家庭手账 × 现代柔和卡片（Warm Family Keepsake & Soft Bento UI）设计规范
enum MimiTheme {
    // 品牌主色：阳光暖橘 + 浅橘底
    static let primary = Color(hex: "F2845C")
    static let primarySoft = Color.adaptive(lightHex: "FFF1EB", darkHex: "3D251C")

    // 多巴胺语义配色
    static let secondary = Color(hex: "34A87B")        // 身体/健康：鼠尾草薄荷绿
    static let secondarySoft = Color.adaptive(lightHex: "EAF7F1", darkHex: "1B3329")

    static let softBlue = Color(hex: "4A90E2")         // 学习/技能：晴空蔚蓝
    static let softBlueSoft = Color.adaptive(lightHex: "EDF4FC", darkHex: "1C2C3F")

    static let accentGold = Color(hex: "F5A623")       // 影像/声音：向日葵暖黄
    static let accentGoldSoft = Color.adaptive(lightHex: "FEF6E7", darkHex: "3A2E18")

    static let softPurple = Color(hex: "7C69EF")       // AI 成长助手：温柔薰衣草紫
    static let softPurpleSoft = Color.adaptive(lightHex: "F2EFFE", darkHex: "2A2542")

    // 页面与卡片背景
    static let background = Color.adaptive(lightHex: "FAF8F5", darkHex: "141210")
    static let cardBackground = Color.adaptive(lightHex: "FFFFFF", darkHex: "1E1B18")
    static let cardWarmGradientStart = Color.adaptive(lightHex: "FFF8F3", darkHex: "28221D")
    static let subtleFill = Color.adaptive(lightHex: "F4EFE9", darkHex: "2A2521")
    static let warmShadow = Color(hex: "2D241E").opacity(0.05)

    static let cornerRadiusLarge: CGFloat = 20
    static let cornerRadiusMedium: CGFloat = 14
    static let cornerRadiusSmall: CGFloat = 10
    static let cardPadding: CGFloat = 16
    static let cardSpacing: CGFloat = 14
}

struct MimiCardModifier: ViewModifier {
    var padding: CGFloat = MimiTheme.cardPadding

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(MimiTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: MimiTheme.cornerRadiusLarge, style: .continuous))
            .shadow(color: MimiTheme.warmShadow, radius: 12, x: 0, y: 4)
    }
}

extension View {
    func mimiCard(padding: CGFloat = MimiTheme.cardPadding) -> some View {
        modifier(MimiCardModifier(padding: padding))
    }

    func mimiLargeTitleStyle() -> some View {
        self.font(.system(size: 28, weight: .bold))
            .tracking(-0.5)
    }

    func mimiMetricNumberStyle() -> some View {
        self.font(.system(.title2, design: .rounded).weight(.bold))
            .monospacedDigit()
    }
}

struct MimiIconBadge: View {
    let systemName: String
    let tint: Color
    let softBackground: Color
    var size: CGFloat = 40
    var iconFontSize: CGFloat = 18
    var cornerRadius: CGFloat = 12

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(softBackground)
                .frame(width: size, height: size)
            Image(systemName: systemName)
                .font(.system(size: iconFontSize, weight: .semibold))
                .foregroundStyle(tint)
        }
    }
}

struct MimiEmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 14) {
            MimiIconBadge(
                systemName: icon,
                tint: MimiTheme.primary,
                softBackground: MimiTheme.primarySoft,
                size: 72,
                iconFontSize: 32,
                cornerRadius: 22
            )
            Text(title)
                .font(.title3.weight(.bold))
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(MimiTheme.primary)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                        .shadow(color: MimiTheme.primary.opacity(0.28), radius: 8, x: 0, y: 4)
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .mimiCard()
        .padding(.horizontal, 16)
    }
}

struct MimiSectionHeader: View {
    let title: String
    let icon: String
    var tint: Color = MimiTheme.primary
    var softBackground: Color?
    var trailingText: String?
    var onTrailingTap: (() -> Void)?

    var body: some View {
        HStack(spacing: 10) {
            MimiIconBadge(
                systemName: icon,
                tint: tint,
                softBackground: softBackground ?? tint.opacity(0.14),
                size: 30,
                iconFontSize: 14,
                cornerRadius: 9
            )
            Text(title)
                .font(.headline.weight(.bold))
            Spacer()
            if let trailingText, let onTrailingTap {
                Button(action: onTrailingTap) {
                    HStack(spacing: 2) {
                        Text(trailingText)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(MimiTheme.primary)
                }
            }
        }
    }
}
