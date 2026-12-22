import SwiftUI

struct JournalView: View {
    @Environment(LibraryStore.self) private var store
    @Environment(\.calendar) private var calendar
    @State private var selected = Date.now
    @State private var month = Date.now
    @State private var isShowingCalendar = true

    private var day: JournalDay { JournalDay(selected) }

    var body: some View {
        layout
            .background(Theme.background)
            .navigationTitle(selected.formatted(.dateTime.weekday(.wide).day().month(.wide)))
            .inlineTitle()
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button("Today") { (selected, month) = (.now, .now) }
                    #if os(iOS)
                    Button("Calendar", systemImage: "calendar") { withAnimation { isShowingCalendar.toggle() } }
                    #endif
                }
            }
    }

    @ViewBuilder private var layout: some View {
        #if os(macOS)
        HStack(spacing: 0) {
            editor
            Divider()
            ScrollView { VStack(spacing: 20) { monthGrid; recent }.padding(20) }.frame(width: 290)
        }
        #else
        VStack(spacing: 0) {
            if isShowingCalendar { monthGrid.padding(.horizontal, 20).padding(.vertical, 8) }
            editor
        }
        #endif
    }

    private var editor: some View { DocumentEditor(location: .journal(day), titlePrompt: nil) }

    private var recent: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(entries.prefix(12), id: \.day) { entry in
                Button { (selected, month) = (entry.day.date, entry.day.date) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.day.date, format: .dateTime.day().month().year()).font(.caption).foregroundStyle(Theme.secondaryText)
                        Text(entry.document.displayTitle).lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var entries: [(day: JournalDay, document: TextDocument)] {
        store.documents.compactMap { location, document in
            if case .journal(let day) = location, !document.body.isEmpty { (day: day, document: document) } else { nil }
        }
        .sorted { $0.day > $1.day }
    }

    // MARK: Calendar

    private var weeks: [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: month), let days = calendar.range(of: .day, in: .month, for: month) else { return [] }
        let lead = (calendar.component(.weekday, from: interval.start) - calendar.firstWeekday + 7) % 7
        return Array(repeating: nil, count: lead) + days.map { calendar.date(byAdding: .day, value: $0 - 1, to: interval.start) }
    }

    private var weekdays: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        return Array(symbols[(calendar.firstWeekday - 1)...] + symbols[..<(calendar.firstWeekday - 1)])
    }

    private var monthGrid: some View {
        VStack(spacing: 10) {
            HStack {
                Text(month, format: .dateTime.month(.wide).year()).font(.headline)
                Spacer()
                Button("Previous month", systemImage: "chevron.left") { shift(-1) }
                Button("Next month", systemImage: "chevron.right") { shift(1) }
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: 2) {
                ForEach(Array(weekdays.enumerated()), id: \.offset) { Text($0.element).font(.caption).foregroundStyle(Theme.secondaryText) }
                ForEach(Array(weeks.enumerated()), id: \.offset) { _, date in
                    if let date { dayButton(date) } else { Color.clear.frame(height: 34) }
                }
            }
        }
    }

    private func dayButton(_ date: Date) -> some View {
        let isSelected = calendar.isDate(date, inSameDayAs: selected)
        let hasEntry = store.documents[.journal(JournalDay(date))]?.body.isEmpty == false
        return Button { selected = date } label: {
            Text(date, format: .dateTime.day())
                .fontWeight(calendar.isDateInToday(date) ? .bold : .regular)
                .foregroundStyle(isSelected ? Theme.obsidian : calendar.isDateInToday(date) ? Theme.accent : Theme.text)
                .frame(maxWidth: .infinity, minHeight: 34)
                .background { if isSelected { Circle().fill(Theme.accent) } }
                .overlay(alignment: .bottom) {
                    if hasEntry { Circle().fill(isSelected ? Theme.obsidian : Theme.accent).frame(width: 4, height: 4).padding(.bottom, 3) }
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(date.formatted(date: .long, time: .omitted) + (hasEntry ? ", has an entry" : ""))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func shift(_ value: Int) { month = calendar.date(byAdding: .month, value: value, to: month) ?? month }
}
