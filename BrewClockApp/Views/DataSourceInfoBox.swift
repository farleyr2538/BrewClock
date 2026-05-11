import SwiftUI

enum DataSource {
    case manual
    case healthKit
    
    var displayName: String {
        switch self {
        case .manual: return "Manual entry"
        case .healthKit: return "Apple Health"
        }
    }
    
    var icon: String {
        switch self {
        case .manual: return "hand.tap.fill"
        case .healthKit: return "heart.text.square.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .manual: return .appAccent
        case .healthKit: return .pink
        }
    }
}

struct DataSourceInfoBox: View {
    let dataSource: DataSource
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: dataSource.icon)
                .font(.system(size: 16))
                .foregroundStyle(dataSource.color)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Data from \(dataSource.displayName)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.appTextPrimary)
                
                Text("You can adjust the times below if needed")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.appTextSecondary)
            }
            
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(dataSource.color.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(dataSource.color.opacity(0.2), lineWidth: 1)
        )
    }
}

#Preview {
    VStack(spacing: 20) {
        DataSourceInfoBox(dataSource: .healthKit)
        DataSourceInfoBox(dataSource: .manual)
    }
    .padding()
}
