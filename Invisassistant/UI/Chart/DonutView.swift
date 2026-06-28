import SwiftUI

struct DonutView: View {
    var fraction: Double
    var color: Color
    var trackColor: Color = Color(UIColor.systemGray5)
    var centerText: String
    var centerCaption: String
    var label: String
    
    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(trackColor, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                
                Circle()
                    .trim(from: 0, to: min(CGFloat(fraction), 1.0))
                    .stroke(color, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear, value: fraction)
                
                VStack {
                    Text(centerText)
                        .font(.headline)
                        .fontWeight(.bold)
                    Text(centerCaption)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            
            HStack(spacing: 6) {
                Circle()
                    .fill(color)
                    .frame(width: 8, height: 8)
                Text(label)
                    .font(.caption)
                    .fontWeight(.medium)
            }
            .padding(.bottom, 16)
        }
    }
}
