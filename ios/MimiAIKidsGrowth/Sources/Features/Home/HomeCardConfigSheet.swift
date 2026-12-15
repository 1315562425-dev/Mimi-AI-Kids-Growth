import SwiftUI

struct HomeCardConfigSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext
    @EnvironmentObject private var appState: AppState

    let child: ChildProfile
    @State private var cardOrder: [HomeCardType] = []
    @State private var hiddenCards: Set<HomeCardType> = []

    var body: some View {
        NavigationStack {
            List {
                Section("显示与排序（长按拖动可调整顺序）") {
                    ForEach(cardOrder) { card in
                        HStack {
                            Image(systemName: "line.3.horizontal")
                                .foregroundStyle(.secondary)
                            Text(card.title)
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { !hiddenCards.contains(card) },
                                set: { isVisible in
                                    if isVisible {
                                        hiddenCards.remove(card)
                                    } else {
                                        hiddenCards.insert(card)
                                    }
                                }
                            ))
                            .labelsHidden()
                        }
                    }
                    .onMove { from, to in
                        cardOrder.move(fromOffsets: from, toOffset: to)
                    }
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle("首页卡片管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        child.updateHomeCardConfig(order: cardOrder, hidden: hiddenCards)
                        do {
                            try PersistenceController.shared.save(context: viewContext)
                            appState.triggerRefresh()
                            dismiss()
                        } catch let error as AppError {
                            appState.activeError = error
                        } catch {
                            appState.activeError = .persistenceFailure(error.localizedDescription)
                        }
                    }
                }
            }
            .onAppear {
                cardOrder = child.orderedHomeCards
                hiddenCards = child.hiddenHomeCards
            }
        }
    }
}
