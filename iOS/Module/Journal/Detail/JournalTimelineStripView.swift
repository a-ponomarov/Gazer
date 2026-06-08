
import SwiftUI

struct JournalTimelineStripView<Item: Hashable, Header: View>: View {

  let items: [Item]
  let currentItem: Item?
  let scrollsToCurrentItem: Bool
  let title: (Item) -> String
  let footer: (Item) -> String?
  let header: (Item) -> Header
  let action: ((Item) -> Void)?

  init(
    items: [Item],
    currentItem: Item?,
    scrollsToCurrentItem: Bool = true,
    title: @escaping (Item) -> String,
    footer: @escaping (Item) -> String? = { _ in nil },
    @ViewBuilder header: @escaping (Item) -> Header,
    action: ((Item) -> Void)? = nil
  ) {
    self.items = items
    self.currentItem = currentItem
    self.scrollsToCurrentItem = scrollsToCurrentItem
    self.title = title
    self.footer = footer
    self.header = header
    self.action = action
  }

  var body: some View {
    ScrollViewReader { proxy in
      ScrollView(.horizontal) {
        LazyHStack(spacing: AppLayout.smallSpacing) {
          ForEach(items, id: \.self) { item in
            chip(for: item)
              .id(item)
          }
        }
        .padding(.vertical, AppLayout.stroke)
      }
      .scrollIndicators(.hidden)
      .onAppear {
        scrollToCurrentItem(using: proxy, animated: false)
      }
      .onChange(of: currentItem) { _, _ in
        scrollToCurrentItem(using: proxy)
      }
    }
  }

  @ViewBuilder
  private func chip(for item: Item) -> some View {
    let isCurrent = currentItem == item

    if let action {
      Button {
        action(item)
      } label: {
        chipLabel(for: item, isCurrent: isCurrent)
      }
      .buttonStyle(.plain)
    } else {
      chipLabel(for: item, isCurrent: isCurrent)
    }
  }

  private func chipLabel(for item: Item, isCurrent: Bool) -> some View {
    VStack(spacing: AppLayout.stroke * 2) {
      header(item)

      Text(title(item))
        .font(.subheadline.weight(isCurrent ? .semibold : .regular))
        .foregroundStyle(isCurrent ? AppColors.primary : AppColors.secondary)
        .lineLimit(1)

      if let footer = footer(item) {
        Text(footer)
          .font(.caption2.weight(isCurrent ? .semibold : .medium))
          .foregroundStyle(isCurrent ? AppColors.primary.opacity(0.72) : AppColors.tertiary)
          .lineLimit(1)
      }
    }
    .multilineTextAlignment(.center)
    .padding(.horizontal, AppLayout.vInset)
    .padding(.vertical, AppLayout.smallSpacing)
    .background(
      isCurrent ? AppColors.surface : AppColors.background.opacity(0.72),
      in: RoundedRectangle(cornerRadius: AppLayout.cardRadius)
    )
  }

  private func scrollToCurrentItem(
    using proxy: ScrollViewProxy,
    animated: Bool = true
  ) {
    guard scrollsToCurrentItem, let currentItem else {
      return
    }

    if animated {
      withAnimation(.easeInOut(duration: 0.2)) {
        proxy.scrollTo(currentItem, anchor: .center)
      }
    } else {
      proxy.scrollTo(currentItem, anchor: .center)
    }
  }

}

extension JournalTimelineStripView where Header == EmptyView {

  init(
    items: [Item],
    currentItem: Item?,
    scrollsToCurrentItem: Bool = true,
    title: @escaping (Item) -> String,
    footer: @escaping (Item) -> String? = { _ in nil },
    action: ((Item) -> Void)? = nil
  ) {
    self.init(
      items: items,
      currentItem: currentItem,
      scrollsToCurrentItem: scrollsToCurrentItem,
      title: title,
      footer: footer,
      header: { _ in EmptyView() },
      action: action
    )
  }

}
