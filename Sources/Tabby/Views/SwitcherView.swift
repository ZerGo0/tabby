import SwiftUI

struct SwitcherView: View {
  let model: SwitcherModel
  let onSelect: (Int) -> Void

  var body: some View {
    ScrollViewReader { proxy in
      ScrollView(.vertical) {
        SwitcherList(model: model, icon: { AppIconCache.icon(for: $0.pid) }, onSelect: onSelect)
      }
      .scrollIndicators(.never)
      .onChange(of: model.selectedIndex) {
        if let id = model.selected?.id { proxy.scrollTo(id) }
      }
    }
  }
}

struct SwitcherList: View {
  let model: SwitcherModel
  let icon: (SwitcherWindow) -> NSImage
  let onSelect: (Int) -> Void

  var body: some View {
    VStack(spacing: SwitcherLayout.rowSpacing) {
      ForEach(Array(model.items.enumerated()), id: \.element.id) { index, window in
        SwitcherRow(window: window, icon: icon(window), isSelected: index == model.selectedIndex)
          .id(window.id)
          .onTapGesture { onSelect(index) }
      }
    }
    .padding(SwitcherLayout.padding)
  }
}

private struct SwitcherRow: View {
  let window: SwitcherWindow
  let icon: NSImage
  let isSelected: Bool

  var body: some View {
    HStack(spacing: SwitcherLayout.iconSpacing) {
      Image(nsImage: icon)
        .resizable()
        .frame(width: SwitcherLayout.iconSize, height: SwitcherLayout.iconSize)
      Text(window.displayTitle)
        .font(.system(size: SwitcherLayout.fontSize))
        .lineLimit(1)
        .truncationMode(.tail)
        .foregroundStyle(textStyle)
      Spacer(minLength: 0)
      HStack(spacing: 4) {
        if window.isMinimized { Image(systemName: "minus.circle") }
        if window.isHidden { Image(systemName: "eye.slash") }
        if window.isFullscreen { Image(systemName: "arrow.up.left.and.arrow.down.right") }
      }
      .font(.system(size: SwitcherLayout.fontSize - 2))
      .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
    }
    .padding(.horizontal, SwitcherLayout.rowPadding)
    .frame(height: SwitcherLayout.rowHeight)
    .background(
      RoundedRectangle(cornerRadius: SwitcherLayout.rowCornerRadius)
        .fill(isSelected ? Color.accentColor : .clear)
    )
    .contentShape(Rectangle())
  }

  private var textStyle: AnyShapeStyle {
    if isSelected { return AnyShapeStyle(.white) }
    return window.isWindowless ? AnyShapeStyle(.secondary) : AnyShapeStyle(.primary)
  }
}
