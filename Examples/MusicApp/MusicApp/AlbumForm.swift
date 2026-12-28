import SettingsUI
import SwiftUI

#if os(iOS)
/// SwiftUI's Form reports scroll phases on iOS but ignores ScrollPosition.
/// Keep the grouped sections and rows in a scroll view we can reposition.
struct AlbumForm<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ForEach(sections: content) { section in
                    VStack(alignment: .leading, spacing: 8) {
                        if !section.header.isEmpty {
                            section.header
                                .font(.headline)
                                .accessibilityAddTraits(.isHeader)
                                .padding(.horizontal, 16)
                        }
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(section.content) { row in
                                if row.id != section.content.first?.id {
                                    Divider()
                                }
                                row
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 10)
                                    .frame(minHeight: 46)
                            }
                        }
                        .padding(.horizontal, 16)
                        .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
                    }
                }
            }
            .padding(20)
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }
}
#else
typealias AlbumForm = SettingsForm
#endif
