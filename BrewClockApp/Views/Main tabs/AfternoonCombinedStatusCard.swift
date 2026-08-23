import SwiftUI

struct AfternoonCombinedStatusCard: View {
    let viewModel: AfternoonTabViewModel

    var body: some View {
        let status = viewModel.healthStatus

        VStack(spacing: 16) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(status.bgColor)
                        .frame(width: 52, height: 52)
                    Image(systemName: viewModel.canStillDrink ? "cup.and.saucer.fill" : "exclamationmark.triangle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(status.color)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.canStillDrink ? "You can still have caffeine" : "Skip the caffeine")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(status.color)

                    if viewModel.canStillDrink {
                        Text(viewModel.cutoffTimeText)
                            .font(.system(size: 13))
                            .foregroundStyle(Color.appTextSecondary)
                    } else {
                        Text("Won't reach half-life by bedtime")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.appTextSecondary)
                    }
                }

                Spacer()
            }

            Rectangle()
                .fill(Color.appBorder)
                .frame(height: 1)

            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Text("If you have a coffee now")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.appTextSecondary)
                    Spacer()
                }

                HStack(spacing: 12) {
                    VStack(spacing: 1) {
                        Text("\(Int(viewModel.percentageAtBedtime * 100))%")
                            .font(.system(size: 24, weight: .light))
                            .foregroundStyle(status.color)
                        Text("AT BEDTIME")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.appTextMuted)
                            .tracking(0.5)
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 16)
                    .background(status.bgColor)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(status.label)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(status.color)
                        Text(status.description)
                            .font(.system(size: 12))
                            .foregroundStyle(Color.appTextSecondary)
                            .lineSpacing(3)
                    }

                    Spacer()
                }
            }
        }
        .padding(20)
        .background(Color.appBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(status.color.opacity(0.2), lineWidth: 1.5)
        )
    }
}
