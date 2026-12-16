import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ZStack {
            if model.hasOnboarded {
                MainTabView()
                    .transition(.opacity.combined(with: .scale(scale: 1.03)))
            } else {
                OnboardingFlow()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.45), value: model.hasOnboarded)
    }
}

struct MainTabView: View {
    enum Tab: Hashable { case learn, review, write, profile }

    @State private var tab: Tab = .learn

    var body: some View {
        TabView(selection: $tab) {
            LearnView()
                .tabItem { Label("Learn", systemImage: "book.closed.fill") }
                .tag(Tab.learn)
            ReviewView()
                .tabItem { Label("Review", systemImage: "arrow.clockwise") }
                .tag(Tab.review)
            WriteView()
                .tabItem { Label("Write", systemImage: "pencil") }
                .tag(Tab.write)
            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.fill") }
                .tag(Tab.profile)
        }
        .onChange(of: tab) { _, _ in Haptics.selection() }
    }
}

#Preview {
    RootView().environmentObject(AppModel()).environmentObject(AuthController())
}
