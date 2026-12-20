import SwiftUI

struct ReadmePreviewSection: View {
    let filename: String
    let content: String
    @Binding var isExpanded: Bool

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Image(systemName: "doc.richtext")
                        .font(.caption)
                        .foregroundStyle(Color.accentColor)

                    Text("\(filename) Preview")
                        .font(.caption.weight(.semibold))

                    Spacer()

                    Text(isExpanded ? "Hide" : "Show")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(Color(nsColor: .controlBackgroundColor).opacity(0.65))

            if isExpanded {
                Divider()
                ScrollView {
                    Text(renderedMarkdown)
                        .font(.caption)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                }
                .frame(maxHeight: 150)
                .background(Color(nsColor: .textBackgroundColor).opacity(0.5))
            }
        }
    }

    private var renderedMarkdown: AttributedString {
        if let parsed = try? AttributedString(
            markdown: content,
            options: AttributedString.MarkdownParsingOptions(
                interpretedSyntax: .inlineOnlyPreservingWhitespace
            )
        ) {
            return parsed
        }
        return AttributedString(content)
    }
}
