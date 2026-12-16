import SwiftUI
import UIKit

@main
struct MicaboApp: App {
    @StateObject private var model = AppModel()
    @StateObject private var auth = AuthController()
    @StateObject private var store = Store()

    init() {
        Self.configureAppearance()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(auth)
                .environmentObject(store)
                .tint(.miBlue)
                // The design is light-only for now.
                .preferredColorScheme(.light)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                // The return of an emailed sign-in link.
                .onOpenURL { url in
                    Task { await auth.handle(callback: url) }
                }
                .onChange(of: store.isPremium) { _, premium in
                    model.isPremium = premium
                }
                .task {
                    store.start()
                    await store.refresh()
                    await store.load()
                }
                .task {
                    auth.attach(model)
                    await auth.restore()
                }
        }
    }

    /// Rounded, heavy navigation titles and a clean tab bar, to match the brand type.
    private static func configureAppearance() {
        let ink = UIColor(Color.miInk)

        let nav = UINavigationBarAppearance()
        nav.configureWithDefaultBackground()
        nav.largeTitleTextAttributes = [.font: UIFont.rounded(34, .black), .foregroundColor: ink]
        nav.titleTextAttributes = [.font: UIFont.rounded(17, .heavy), .foregroundColor: ink]
        UINavigationBar.appearance().standardAppearance = nav
        UINavigationBar.appearance().compactAppearance = nav

        let navEdge = UINavigationBarAppearance()
        navEdge.configureWithTransparentBackground()
        navEdge.largeTitleTextAttributes = nav.largeTitleTextAttributes
        navEdge.titleTextAttributes = nav.titleTextAttributes
        UINavigationBar.appearance().scrollEdgeAppearance = navEdge

        let tab = UITabBarAppearance()
        tab.configureWithDefaultBackground()
        let item = UITabBarItemAppearance()
        item.normal.titleTextAttributes = [.font: UIFont.rounded(11, .bold)]
        item.selected.titleTextAttributes = [.font: UIFont.rounded(11, .heavy)]
        tab.stackedLayoutAppearance = item
        tab.inlineLayoutAppearance = item
        tab.compactInlineLayoutAppearance = item
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
    }
}

extension UIFont {
    static func rounded(_ size: CGFloat, _ weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        guard let descriptor = base.fontDescriptor.withDesign(.rounded) else { return base }
        return UIFont(descriptor: descriptor, size: size)
    }
}
