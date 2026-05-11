import SwiftUI

struct AfternoonTab: View {
    @Environment(AppSettings.self) private var settings
    @Binding var showSettings: Bool
    @State private var now = Date()
    @State private var editingPopup: PopupType?
    @State private var tempValue: String = ""

    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    enum PopupType {
        case caffeineMg, cutoffHours
    }

    private var hoursToBed: Double {
        max(0, settings.bedtimeDate.timeIntervalSince(now) / 3600)
    }

    private var caffeineAtBedtime: Double {
        CaffeineModel.caffeineLevel(hoursAfterDrink: hoursToBed, initialMg: Double(settings.caffeineMg))
    }

    private var caffeineAtBedtimeRounded: Int { Int(caffeineAtBedtime.rounded()) }

    private var healthStatus: (color: Color, bgColor: Color, label: String, description: String) {
        if caffeineAtBedtimeRounded <= 25 {
            return (.appCoffeeGreen, Color.appCoffeeGreen.opacity(0.1), "Low impact on sleep", "This amount is unlikely to affect your sleep quality.")
        } else if caffeineAtBedtimeRounded <= 50 {
            return (.appAccent, Color.appAccent.opacity(0.1), "Moderate impact", "May delay sleep onset and reduce sleep quality.")
        } else {
            return (.appAccentWarm, Color.appAccentWarm.opacity(0.1), "High impact on sleep", "Likely to significantly disrupt your sleep.")
        }
    }

    private var latestDrinkTime: Date {
        settings.bedtimeDate.addingTimeInterval(-settings.caffeineClearanceHours * 3600)
    }

    private var canStillDrink: Bool {
        latestDrinkTime > now
    }

    private var hoursUntilCutoff: Double {
        max(0, latestDrinkTime.timeIntervalSince(now) / 3600)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button {
                        showSettings = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "moon.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(Color.appAccentCool)
                            Text("Bed at \(formatTime(settings.bedtimeDate))")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Color.appTextSecondary)
                        }
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 16))
                            .foregroundStyle(Color.appTextSecondary)
                            .frame(width: 40, height: 40)
                            .background(Color.appBgCard)
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)

                // Hero section
                VStack(spacing: -2) {
                    if canStillDrink {
                        Text(formatTime(latestDrinkTime))
                            .font(.system(size: 44, weight: .ultraLight))
                            .foregroundStyle(Color.appCoffeeGreen)
                    } else {
                        Text("Too late")
                            .font(.system(size: 44, weight: .ultraLight))
                            .foregroundStyle(Color.appAccentWarm)
                    }

                    Text(canStillDrink ? "LATEST YOU CAN HAVE COFFEE" : "CAFFEINE CUTOFF HAS PASSED")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.appTextMuted)
                        .tracking(2)
                }
                .padding(.top, 8)
                .padding(.bottom, 16)

                // Graph card
                VStack(alignment: .leading, spacing: 8) {
                    Text("IF YOU DRINK A CUP NOW")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.appTextSecondary)
                        .tracking(1)

                    CaffeineChartView(
                        bedtime: settings.bedtimeDate,
                        caffeineMg: settings.caffeineMg,
                        clearanceHours: settings.caffeineClearanceHours
                    )
                }
                .padding(16)
                .background(Color.appBgCard)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.appBorder, lineWidth: 1)
                )
                .padding(.horizontal, 20)

                // Legend
                HStack(spacing: 16) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color.appCoffeeBrown)
                            .frame(width: 7, height: 7)
                        Text("Caffeine")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.appTextMuted)
                    }
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.appCoffeeGreen.opacity(0.6))
                            .frame(width: 14, height: 2.5)
                        Text("Sleep-safe (\u{2264}25mg)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.appTextMuted)
                    }
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 1)
                            .fill(Color.appAccentCool.opacity(0.6))
                            .frame(width: 14, height: 2)
                        Text("Bedtime")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color.appTextMuted)
                    }
                }
                .padding(.top, 12)

                // Caffeine info box
                caffeineInfoBox
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                // Status card
                statusCard
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                // Info chips
                HStack(spacing: 10) {
                    infoChip(label: "HALF-LIFE", value: "~5-6 hrs", tappable: false)
                    infoChip(label: "CUP OF COFFEE", value: "~\(settings.caffeineMg)mg", tappable: true) {
                        editingPopup = .caffeineMg
                        tempValue = String(settings.caffeineMg)
                    }
                    infoChip(label: "CUTOFF", value: "\(formatClearance(settings.caffeineClearanceHours))h before", tappable: true) {
                        editingPopup = .cutoffHours
                        tempValue = formatClearance(settings.caffeineClearanceHours)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
        }
        .background(Color.appBg)
        .onReceive(timer) { _ in
            now = Date()
        }
        .sheet(item: $editingPopup) { popup in
            popupSheet(for: popup)
                .presentationDetents([.height(300)])
                .presentationDragIndicator(.visible)
        }
    }

    @ViewBuilder
    private var caffeineInfoBox: some View {
        let status = healthStatus
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(status.bgColor)
                        .frame(width: 36, height: 36)
                    Image(systemName: "cup.and.saucer.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(status.color)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("If you have a coffee now")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.appTextSecondary)
                    Text(status.label)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(status.color)
                }

                Spacer()
            }

            HStack(spacing: 12) {
                VStack(spacing: 1) {
                    Text("\(caffeineAtBedtimeRounded)mg")
                        .font(.system(size: 20, weight: .light))
                        .foregroundStyle(status.color)
                    Text("AT BEDTIME")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color.appTextMuted)
                        .tracking(0.5)
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 14)
                .background(status.bgColor)
                .clipShape(RoundedRectangle(cornerRadius: 12))

                Text(status.description)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.appTextSecondary)
                    .lineSpacing(3)

                Spacer()
            }
        }
        .padding(16)
        .background(Color.appBgCard)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(status.color.opacity(0.2), lineWidth: 1)
        )
    }

    @ViewBuilder
    private var statusCard: some View {
        if canStillDrink {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.appCoffeeGreen.opacity(0.12))
                        .frame(width: 52, height: 52)
                    Image(systemName: "cup.and.saucer.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.appCoffeeGreen)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("You can still have coffee")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.appCoffeeGreen)
                    Text(cutoffTimeText)
                        .font(.system(size: 13))
                        .foregroundStyle(Color.appTextSecondary)
                }

                Spacer()
            }
            .padding(20)
            .background(Color.appBgCard)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.appBorder, lineWidth: 1)
            )
        } else {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.appAccentWarm.opacity(0.12))
                        .frame(width: 52, height: 52)
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.appAccentWarm)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Skip the caffeine")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Color.appAccentWarm)
                    Text("A cup now would leave ~\(Int(caffeineAtBedtime))mg in your system at bedtime")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.appTextSecondary)
                }

                Spacer()
            }
            .padding(20)
            .background(Color.appBgCard)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.appBorder, lineWidth: 1)
            )
        }
    }

    private var cutoffTimeText: String {
        if hoursUntilCutoff >= 1 {
            let h = Int(hoursUntilCutoff)
            let m = Int((hoursUntilCutoff.truncatingRemainder(dividingBy: 1)) * 60)
            return "\(h)h \(m)m until your cutoff"
        }
        return "\(Int(hoursUntilCutoff * 60))m until your cutoff"
    }

    @ViewBuilder
    private func infoChip(label: String, value: String, tappable: Bool, action: (() -> Void)? = nil) -> some View {
        if tappable, let action = action {
            Button(action: action) {
                chipContent(label: label, value: value)
            }
            .buttonStyle(.plain)
        } else {
            chipContent(label: label, value: value)
        }
    }

    @ViewBuilder
    private func chipContent(label: String, value: String) -> some View {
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

    @ViewBuilder
    private func popupSheet(for popup: PopupType) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(popup == .caffeineMg ? "Caffeine per cup" : "Hours before bed")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.appTextPrimary)
                Spacer()
                Button {
                    editingPopup = nil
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

            Text(popup == .caffeineMg
                 ? "How much caffeine (mg) is in your typical cup of coffee?"
                 : "The general recommendation is 6 hours minimum, but many sleep experts suggest 8\u{2013}10 hours for optimal sleep quality.")
                .font(.system(size: 13))
                .foregroundStyle(Color.appTextSecondary)
                .lineSpacing(3)
                .padding(.horizontal, 24)
                .padding(.top, 8)

            // Stepper
            HStack(spacing: 16) {
                Button {
                    adjustPopupValue(delta: popup == .cutoffHours ? -1 : -5)
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Color.appTextPrimary)
                        .frame(width: 44, height: 44)
                        .background(Color.appSurface)
                        .clipShape(Circle())
                }

                VStack(spacing: 2) {
                    Text(tempValue)
                        .font(.system(size: 32, weight: .light))
                        .foregroundStyle(Color.appTextPrimary)
                        .monospacedDigit()
                    Text(popup == .caffeineMg ? "mg" : "hours")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.appTextMuted)
                }
                .frame(minWidth: 80)

                Button {
                    adjustPopupValue(delta: popup == .cutoffHours ? 1 : 5)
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
                savePopupValue()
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

    private func adjustPopupValue(delta: Int) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        let current = Double(tempValue) ?? 0
        let next: Double
        if editingPopup == .cutoffHours {
            next = max(1, current + Double(delta))
            tempValue = formatClearance(next)
        } else {
            next = max(10, current + Double(delta))
            tempValue = String(Int(next))
        }
    }

    private func savePopupValue() {
        guard let num = Double(tempValue), num > 0 else {
            editingPopup = nil
            return
        }
        if editingPopup == .caffeineMg {
            settings.caffeineMg = Int(num.rounded())
        } else if editingPopup == .cutoffHours {
            settings.caffeineClearanceHours = (num * 10).rounded() / 10
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        editingPopup = nil
    }

    private func formatTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f.string(from: date)
    }

    private func formatClearance(_ hours: Double) -> String {
        if hours == hours.rounded() {
            return String(Int(hours))
        }
        return String(format: "%.1f", hours)
    }
}

extension AfternoonTab.PopupType: Identifiable {
    var id: String {
        switch self {
        case .caffeineMg: return "caffeineMg"
        case .cutoffHours: return "cutoffHours"
        }
    }
}
