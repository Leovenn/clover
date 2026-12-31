import SwiftUI

/// The menu bar panel: one row per account over a footer.
struct PanelView: View {
    let model: AppModel

    var body: some View {
        if model.isPanelOpen { content }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            if model.claudeMissing {
                notice("未找到 claude：请先在终端运行一次 cl，或确认 Claude Code 已安装")
            }
            if model.rows.isEmpty {
                notice("还没有账号。登录 ~/.claude，或在终端运行 cl add <名称>")
            } else {
                AccountList(model: model)
            }
            Divider()
            PanelFooter(model: model)
        }
        .frame(width: 340)
    }

    private func notice(_ text: String) -> some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(.secondary)
            .padding(14)
    }
}

/// The accounts. The height follows their number, never their contents, so a refresh that adds
/// or drops a line cannot resize the panel; what does not fit scrolls. Beyond three accounts it
/// stops growing, and the next one's name shows that there is more.
private struct AccountList: View {
    let model: AppModel
    @State private var hovered: String?
    @Namespace private var highlight
    /// One account with both quota windows, and the divider under it.
    private static let maxVisibleRows = 3, rowHeight: CGFloat = 121, peek: CGFloat = 28

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(model.rows.enumerated()), id: \.element.id) { index, row in
                    if index > 0 { Divider() }
                    AccountRow(row: row, index: index, model: model)
                        .background { if hovered == row.id { rowHighlight } }
                        .contentShape(.rect)
                        .onHover { inside in
                            withAnimation(.smooth(duration: 0.22)) {
                                if inside { hovered = row.id } else if hovered == row.id { hovered = nil }
                            }
                        }
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: height)
        .padding(.top, 4)
    }

    private var height: CGFloat {
        model.rows.count > Self.maxVisibleRows
            ? CGFloat(Self.maxVisibleRows) * Self.rowHeight + Self.peek
            : CGFloat(model.rows.count) * Self.rowHeight - 1
    }

    /// Shared by all rows, so it glides from one to the next.
    private var rowHighlight: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(.primary.opacity(0.045))
            .padding(4)
            .matchedGeometryEffect(id: "row", in: highlight)
    }
}

/// "刚刚", "3 分钟前", "2 小时前", "1 天前".
enum Elapsed {
    static func text(since date: Date) -> String {
        let minutes = max(0, Int(-date.timeIntervalSinceNow / 60))
        switch minutes {
        case 0: return "刚刚"
        case ..<60: return "\(minutes) 分钟前"
        case ..<1440: return "\(minutes / 60) 小时前"
        default: return "\(minutes / 1440) 天前"
        }
    }
}
