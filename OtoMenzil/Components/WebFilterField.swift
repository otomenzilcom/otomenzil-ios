import SwiftUI

struct WebFilterField<T: Hashable>: View {
    let title: String
    @Binding var selection: T
    let options: [(value: T, label: String)]

    private var selectedLabel: String {
        options.first(where: { $0.value == selection })?.label ?? ""
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(AppTheme.stone450)
                .tracking(0.4)

            Menu {
                ForEach(options.indices, id: \.self) { index in
                    let option = options[index]
                    Button(option.label) {
                        selection = option.value
                    }
                }
            } label: {
                HStack {
                    Text(selectedLabel)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.stone800)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(AppTheme.stone500)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(AppTheme.inputBackground)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .tint(AppTheme.stone800)
        }
    }
}
