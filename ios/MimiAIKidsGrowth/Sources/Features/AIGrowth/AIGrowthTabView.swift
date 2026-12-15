import SwiftUI

struct AIGrowthTabView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("AI 成长助手") {
                    Label("AI 成长问答", systemImage: "bubble.left.and.sparkles")
                    Label("AI 自动整理草稿", systemImage: "wand.and.stars")
                    Label("月度 / 年度成长报告", systemImage: "doc.richtext")
                    Label("成长趋势分析与活动建议", systemImage: "chart.line.uptrend.xyaxis")
                    Label("亲子故事与人生故事书", systemImage: "book.pages")
                }
            }
            .navigationTitle("AI 成长")
        }
    }
}
