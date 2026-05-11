import SwiftUI

struct TimePickerRow: View {
    let label: String
    @Binding var time: Date
    
    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.appTextSecondary)
                .tracking(1.2)
            
            Spacer()
            
            DatePicker(
                "",
                selection: $time,
                displayedComponents: [.hourAndMinute]
            )
            .labelsHidden()
            .datePickerStyle(.compact)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
}

#Preview {
    @Previewable @State var time = Date()
    
    VStack(spacing: 0) {
        TimePickerRow(label: "WOKE UP AT", time: $time)
        Divider()
        TimePickerRow(label: "BEDTIME", time: $time)
    }
    .background(Color.gray.opacity(0.1))
    .clipShape(RoundedRectangle(cornerRadius: 16))
}
