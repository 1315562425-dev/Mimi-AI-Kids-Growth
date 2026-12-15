import SwiftUI

struct AlbumTabView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("数字记忆博物馆") {
                    Label("照片与回收站", systemImage: "photo.on.rectangle")
                    Label("视频档案", systemImage: "video")
                    Label("声音成长档案", systemImage: "waveform")
                    Label("作品收藏馆 (OCR)", systemImage: "paintbrush")
                    Label("人生足迹地图", systemImage: "map")
                    Label("成长采访与年龄对比", systemImage: "person.2.crop.square.stack")
                }
            }
            .navigationTitle("成长相册")
        }
    }
}
