import SwiftUI

struct AfternoonInfoChip: View {
    let label: String
    let value: String
    var tappable: Bool = false
    var action: (() -> Void)? = nil

    var body: some View {
        if tappable, let action = action {
            Button(action: action) {
                chipContent
            }
            .buttonStyle(.plain)
        } else {
            chipContent
        }
    }

    private var chipContent: some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Color.appTextMuted)
                .tracking(0.5)
            Text(value)
                .font(.system(size: 16, weight: .light))
                .foregroundStyle(Color.appTextPrimary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.appBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.appBorder, lineWidth: 1)
        )
    }
}
