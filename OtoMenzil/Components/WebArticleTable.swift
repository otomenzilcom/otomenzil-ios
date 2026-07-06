import SwiftUI

struct WebArticleTable: View {
    let headers: [String]
    let rows: [[String]]
    var highlightFirstRate = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(headers, id: \.self) { header in
                    Text(header)
                        .font(.web(size: 10, weight: .black))
                        .foregroundStyle(AppTheme.stone900)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                }
            }
            .background(
                LinearGradient(
                    colors: [Color(hex: 0xF0FDF4), Color(hex: 0xECFDF5)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(alignment: .bottom) {
                Rectangle().fill(Color(hex: 0xBBF7D0)).frame(height: 1)
            }

            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(spacing: 0) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, cell in
                        Text(cell)
                            .font(.web(size: 11, weight: cellStyle(for: cell).weight))
                            .foregroundStyle(cellStyle(for: cell).color)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                    }
                }
                .background(index.isMultiple(of: 2) ? Color(hex: 0xFAFAF9) : Color.white)
                .overlay(alignment: .bottom) {
                    if index < rows.count - 1 {
                        Rectangle().fill(Color(hex: 0xF5F5F4)).frame(height: 1)
                    }
                }
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(AppTheme.border))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 2, y: 1)
    }

    private func cellStyle(for cell: String) -> (color: Color, weight: Font.Weight) {
        if cell.contains("Kredi kullanılamaz") {
            return (Color(hex: 0xDC2626), .bold)
        }
        if highlightFirstRate && cell.contains("%70") {
            return (AppTheme.emerald700, .bold)
        }
        if cell.contains("%") {
            return (AppTheme.stone800, .bold)
        }
        return (AppTheme.stone700, .medium)
    }
}
