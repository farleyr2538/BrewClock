import SwiftUI

struct SciencePage: View {
    
    let onNext: () -> Void
    @State private var appeared = false
    @State var tabPage : Int? = 0
    let navigationArrowSize : CGFloat = 40
    
    var imageName : String {
        if tabPage == 6 {
            return "arrow.counterclockwise.circle"
        } else {
            return "arrow.right.circle"
        }
    }
    
    struct TabPage : Identifiable, Hashable {
        let id: Int
        let emoji : String
        let description : String
    }
    
    var body: some View {
          
        let data : [TabPage] = [
            TabPage(
                id: 0,
                emoji: "💡",
                description: "Cortisol is a hormone in our body that makes us alert. One of its roles is your body's built-in morning energiser."
            ),
            TabPage(
                id: 1,
                emoji: "⚡️",
                description: "We naturally get a spike of cortisol within the first 30–45 minutes of waking up to wake us up."
            ),
            TabPage(
                id: 2,
                emoji: "📈",
                description: "Drinking coffee immediately after waking up means combining a natural stimulant with an artificial one. This can lead to an “energy crash” when they both wear off."
            ),
            TabPage(
                id: 3,
                emoji: "😣",
                description: "If done habitually, it also risks caffeine dependence as your body loses its dependence on cortisol over time and becomes more dependent on caffeine."
            ),
            TabPage(
                id: 4,
                emoji: "⏰",
                description: "Delaying caffeine intake by 90 minutes after waking allows cortisol to peak and fall before taking any additional stimulant."
            ),
            TabPage(
                id: 5,
                emoji: "💪",
                description: "This means your energy level is more consistent and sustainable throughout the day. It helps to prevent energy slumps and lessens your need for subsequent caffeine."
            ),
            TabPage(
                id: 6,
                emoji: "👍",
                description: "Many caffeine drinkers find that this approach leads to a more sustainable energy level throughout the day."
            )
        ]
                
        VStack {
            
            // icon
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.12))
                    .frame(width: 120, height: 120)
                
                Image(systemName: "lightbulb.fill")
                    .font(.system(size: 50))
                    .foregroundStyle(Color.blue)
            }
            .scaleEffect(appeared ? 1 : 0.8)
            .padding(.vertical, 10)
            
            VStack(spacing: 12) {
                Text("The Science")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Color.appTextPrimary)
                    .multilineTextAlignment(.center)
                
                Text("How caffeine timing affects your energy")
                    .font(.system(size: 17))
                    .foregroundStyle(Color.appTextSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.bottom, 20)
                
            VStack {
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(data, id: \.id) { tabData in
                            VStack(alignment: .leading) {
                                HStack {
                                    Text((tabData.id + 1).description + ".")
                                        .font(Font.system(size: 24, weight: .bold))
                                    Text(tabData.emoji)
                                        .font(.system(size: 24, weight: .bold))
                                }
                                Text(tabData.description)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 20)
                            .containerRelativeFrame(.horizontal)
                            .id(tabData.id)
                        }
                    }
                    .scrollTargetLayout()
                }
                .frame(minHeight: 160)
                .padding(.top, 15)
                
                .scrollPosition(id: $tabPage)
                .scrollTargetBehavior(.paging)
                .scrollIndicators(.automatic)
                
                VStack {
                                        
                    HStack {
                        
                        if let unwrappedTabPage = tabPage, unwrappedTabPage > 0 {
                            Button {
                                withAnimation {
                                    tabPage = unwrappedTabPage - 1
                                }
                            } label: {
                                Image(systemName: "arrow.left.circle")
                                    .font(.system(size: navigationArrowSize))
                                    .foregroundStyle(Color.gray.opacity(0.5))
                            }
                        }
                        
                        Spacer()
                        
                        if let unwrappedTabPage = tabPage {
                            Button {
                                if tabPage == 6 {
                                    withAnimation {
                                        tabPage = 0
                                    }
                                } else {
                                    withAnimation {
                                        tabPage = unwrappedTabPage + 1
                                    }
                                }
                            } label: {
                                Image(systemName: imageName)
                                    .foregroundStyle(.gray.opacity(0.5))
                                    .font(.system(size: navigationArrowSize))
                            }
                        }
                        
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 15)
                }
                
                
            }
            .overlay(
                RoundedRectangle(cornerRadius: 20.0)
                    .stroke(Color.appBorder, lineWidth: 1)
            )
            .background(Color.appBgCard)
            
            HStack { // warning HStack
                
                HStack(spacing: 15) {
                
                    Image(systemName: "exclamationmark.circle")
                        .foregroundStyle(.orange)
                        .font(.system(size: 25))
                        
                        
                    Text("BrewClock only provides an approximate estimate of your adenosine levels assuming average physiology, and based on your wake-up time.")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.gray)
                }
                .padding()
            }
            .background(Color.appBgCard)
            //.clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.appBorder, lineWidth: 1)
            )
            
            Spacer()
            
        }
        .padding(.horizontal, 20)
        .padding(.top, 20)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 20)
        .onAppear {
            withAnimation(.easeOut(duration: 0.6).delay(0.2)) {
                appeared = true
            }
        }
    }
}

#Preview("Science Page") {
    SciencePage(onNext: {})
}
