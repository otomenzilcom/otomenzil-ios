import SwiftUI

struct CarSpecDeckView: View {
    let rangeKm: Int?
    let batteryKwh: Double?
    let powerHp: Int?
    let accelerationSec: Double?

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
            specLine("Menzil", value: rangeKm.map { "\($0) km" })
            specLine("Batarya", value: batteryKwh.map { formatBattery($0) })
            specLine("Güç", value: powerHp.map { "\($0) HP" })
            specLine("0-100", value: accelerationSec.map { formatAcceleration($0) })
        }
        .font(.system(size: 10, weight: .semibold))
        .foregroundStyle(AppTheme.stone500)
        .padding(10)
        .background(AppTheme.stone50)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(hex: 0xF3F4F6), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func specLine(_ title: String, value: String?) -> some View {
        HStack(spacing: 4) {
            Text("\(title):")
            Text(value ?? "—")
                .fontWeight(.black)
                .foregroundStyle(AppTheme.stone850)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func formatBattery(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0
            ? "\(Int(value)) kWh"
            : String(format: "%.1f kWh", value)
    }

    private func formatAcceleration(_ value: Double) -> String {
        String(format: "%.1f sn", value)
    }
}
