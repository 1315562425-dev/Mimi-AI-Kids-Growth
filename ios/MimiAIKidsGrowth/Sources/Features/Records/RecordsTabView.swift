import SwiftUI

struct RecordsTabView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("成长记录分类") {
                    Label("身体发育与生长曲线", systemImage: "ruler")
                    Label("健康档案与疫苗接种", systemImage: "cross.case")
                    Label("学习成长", systemImage: "book")
                    Label("生活成长与里程碑", systemImage: "flag")
                    Label("性格与情绪观察", systemImage: "heart")
                    Label("兴趣技能树与生活习惯", systemImage: "star")
                }
            }
            .navigationTitle("成长记录")
        }
    }
}
