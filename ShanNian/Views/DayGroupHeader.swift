import SwiftUI

struct DayGroupHeader: View {
    let date: Date
    let count: Int

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(Idea.dayMainTitle(for: date))
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .foregroundStyle(Theme.ink)

            Text(Idea.dayWeekdayLabel(for: date))
                .font(.system(.caption, design: .rounded))
                .foregroundStyle(Theme.secondaryInk)

            Spacer(minLength: 8)

            Text("\(count) 个")
                .font(.system(.caption2, design: .rounded, weight: .medium))
                .foregroundStyle(Theme.secondaryInk)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Theme.field, in: Capsule())
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 4)
        .background(Theme.canvas)
        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
        .textCase(nil)
        .accessibilityElement(children: .combine)
    }
}
