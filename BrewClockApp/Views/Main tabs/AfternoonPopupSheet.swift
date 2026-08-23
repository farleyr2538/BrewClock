import SwiftUI

struct AfternoonPopupSheet: View {
    let viewModel: AfternoonTabViewModel

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Caffeine half-life")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                Spacer()
                Button {
                    viewModel.dismissPopup()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.appTextSecondary)
                        .frame(width: 32, height: 32)
                        .background(Color.appSurface)
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)

            Text("The half-life is how long it takes for caffeine to drop to 50%. Most people: 5-7 hours. Adjust based on your metabolism.")
                .font(.system(size: 13))
                .foregroundStyle(Color.appTextSecondary)
                .lineSpacing(3)
                .padding(.horizontal, 24)
                .padding(.top, 8)

            HStack(spacing: 16) {
                Button {
                    viewModel.adjustPopupValue(delta: -1)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.appTextPrimary)
                        .frame(width: 44, height: 44)
                        .background(Color.appSurface)
                        .clipShape(Circle())
                }

                VStack(spacing: 2) {
                    Text(viewModel.displayedTempValue)
                        .font(.system(size: 32, weight: .light))
                        .foregroundStyle(Color.appTextPrimary)
                        .monospacedDigit()
                    Text("hours")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.appTextMuted)
                }
                .frame(minWidth: 80)

                Button {
                    viewModel.adjustPopupValue(delta: 1)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.appTextPrimary)
                        .frame(width: 44, height: 44)
                        .background(Color.appSurface)
                        .clipShape(Circle())
                }
            }
            .padding(.top, 20)

            Button {
                viewModel.savePopupValue()
            } label: {
                Text("Save")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.appAccentCool)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)

            Spacer()
        }
        .background(Color.appBgCard)
    }
}
