import SwiftUI
import SpriteKit

@main
struct VelenoGameApp: App {
    var body: some Scene {
        WindowGroup {
            GameContainerView()
        }
    }
}

struct GameContainerView: View {
    @State private var scene: GameScene = {
        let scene = GameScene(size: GameConfig.sceneSize)
        scene.scaleMode = .aspectFit
        return scene
    }()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            SpriteView(scene: scene)
        }
        .statusBarHidden(true)
    }
}
