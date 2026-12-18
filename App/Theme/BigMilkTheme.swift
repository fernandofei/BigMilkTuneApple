import SwiftUI

enum BigMilkColors {
    static let background = Color(hex: 0x0B0B0F)
    static let backgroundTopGlow = Color(hex: 0x1F0A10)
    static let aboutTopGlow = Color(hex: 0x280B12)
    static let surfaceDark = Color(hex: 0x14141B)
    static let surfaceElevated = Color(hex: 0x1E1E28)
    static let borderSubtle = Color(hex: 0x2A2A36)

    static let candyAppleRed = Color(hex: 0xD91E3A)
    static let crimsonGlow = Color(hex: 0xFF4D6A)
    static let mapleWarm = Color(hex: 0xE7C796)

    static let tuneGreen = Color(hex: 0x2EE57D)
    static let tuneAmber = Color(hex: 0xFFB020)
    static let tuneRed = Color(hex: 0xFF4D5A)

    static let textPrimary = Color(hex: 0xF5F5F7)
    static let textSecondary = Color(hex: 0xA6A6B5)
    static let trackDark = Color(hex: 0x23232E)
    static let tickInactive = Color(hex: 0x5A5A6D)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

/// Pure SwiftUI wrapping flow layout (iOS 16+ / watchOS 9+).
@available(iOS 16.0, watchOS 9.0, *)
struct PillFlowLayout: Layout {
    var spacing: CGFloat = 8
    var alignment: HorizontalAlignment = .leading

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let rows = computeRows(maxWidth: maxWidth, subviews: subviews)
        let totalHeight = rows.reduce(CGFloat(0)) { acc, row in
            acc + row.height
        } + CGFloat(max(0, rows.count - 1)) * spacing
        let widest = rows.map(\.width).max() ?? 0
        return CGSize(width: min(maxWidth, widest), height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(maxWidth: bounds.width, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x: CGFloat
            switch alignment {
            case .center:
                x = bounds.minX + (bounds.width - row.width) / 2.0
            case .trailing:
                x = bounds.maxX - row.width
            default:
                x = bounds.minX
            }
            for item in row.items {
                item.subview.place(
                    at: CGPoint(x: x, y: y + (row.height - item.size.height) / 2.0),
                    proposal: ProposedViewSize(item.size)
                )
                x += item.size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var items: [(subview: LayoutSubview, size: CGSize)] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func computeRows(maxWidth: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var current = Row()

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            let neededWidth = current.items.isEmpty ? size.width : current.width + spacing + size.width
            if !current.items.isEmpty && neededWidth > maxWidth {
                rows.append(current)
                current = Row()
            }
            if !current.items.isEmpty {
                current.width += spacing
            }
            current.items.append((subview, size))
            current.width += size.width
            current.height = max(current.height, size.height)
        }
        if !current.items.isEmpty {
            rows.append(current)
        }
        return rows
    }
}

/// Cross-version pill flow container supporting both iOS 15 (via LazyVGrid) and iOS 16+ (via Layout).
struct AdaptivePillContainer<Content: View>: View {
    var spacing: CGFloat = 8
    var alignment: HorizontalAlignment = .leading
    var minItemWidth: CGFloat = 88
    @ViewBuilder var content: () -> Content

    var body: some View {
        if #available(iOS 16.0, watchOS 9.0, *) {
            PillFlowLayout(spacing: spacing, alignment: alignment) {
                content()
            }
        } else {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: minItemWidth), spacing: spacing)],
                alignment: alignment,
                spacing: spacing
            ) {
                content()
            }
        }
    }
}

extension View {
    @ViewBuilder
    func sheetDetentsCompat() -> some View {
        if #available(iOS 16.0, *) {
            self
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        } else {
            self
        }
    }
}
