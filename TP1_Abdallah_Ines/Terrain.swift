import SpriteKit

final class Terrain: SKNode {
    private var largeurBloc: CGFloat = 60
    private lazy var terrainTexture: SKTexture = SKTexture(imageNamed: "terrain")
    private let hauteurMinRatio: CGFloat = 0.05   // 5% of scene height
    private let hauteurMaxRatio: CGFloat = 0.25   // 25% of scene height (half of the half)
    var vitesse: CGFloat = 220                    // configurable scrolling speed
    private let nombreBlocs = 40                  // enough to cover and recycle smoothly

    private(set) var blocs: [SKSpriteNode] = []
    private var baseY: CGFloat = 0
    
    override init() {
        super.init()
        zPosition = 1
        name = "Terrain"
    }
    
    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    func creerTerrain(dans scene: SKScene) {
        // Compute baseY at the bottom of the scene
        baseY = scene.frame.minY
        let sceneHeight = scene.size.height
        let hauteurMin = max(20, sceneHeight * hauteurMinRatio)
        let hauteurMax = max(hauteurMin, sceneHeight * hauteurMaxRatio)
        
        // Remove existing blocks if any
        blocs.forEach { $0.removeFromParent() }
        blocs.removeAll()
        
        // Create enough blocks to cover width and allow recycling
        let neededBlocks = max(nombreBlocs, Int(ceil(scene.size.width / largeurBloc)) + 5)
        for i in 0..<neededBlocks {
            let maxTargetHeight = scene.size.height * 0.20
            let minTargetHeight = max(20, scene.size.height * hauteurMinRatio)
            let targetHeight = CGFloat.random(in: minTargetHeight...maxTargetHeight)
            
            let bloc = SKSpriteNode(texture: terrainTexture)
            let nativeSize = terrainTexture.size()
            let uniformScale = targetHeight / nativeSize.height
            bloc.setScale(uniformScale)
            bloc.anchorPoint = CGPoint(x: 0, y: 0)
            let previousMaxX = i == 0 ? scene.frame.minX : (blocs.last?.position.x ?? scene.frame.minX) + (blocs.last?.size.width ?? 0)
            bloc.position = CGPoint(x: previousMaxX, y: baseY)
            
            // Physics: static ground blocks
            let body = SKPhysicsBody(rectangleOf: CGSize(width: bloc.size.width, height: targetHeight), center: CGPoint(x: bloc.size.width/2, y: targetHeight/2))
            body.isDynamic = false
            body.affectedByGravity = false
            // Use GameScene.PhysicsCategory if available; otherwise set default categories
            if let physicsCategoryGround = (NSClassFromString("GameScene") as? AnyObject.Type)?
                .value(forKeyPath: "PhysicsCategory.ground") as? UInt32 {
                body.categoryBitMask = physicsCategoryGround
                body.collisionBitMask = 0xFFFFFFFF
                body.contactTestBitMask = 0
            } else {
                body.categoryBitMask = 0x1 << 1 // ground default
                body.collisionBitMask = 0xFFFFFFFF
                body.contactTestBitMask = 0
            }
            bloc.physicsBody = body
            
            scene.addChild(bloc)
            blocs.append(bloc)
        }
    }
    
    func avancerTerrain(deltaTime dt: TimeInterval, in scene: SKScene) {
        let deplacement = vitesse * CGFloat(dt)
        for bloc in blocs {
            bloc.position.x -= deplacement
            if bloc.position.x + bloc.size.width < scene.frame.minX {
                recycler(bloc: bloc, in: scene)
            }
        }
    }
    
    private func recycler(bloc: SKSpriteNode, in scene: SKScene) {
        let sceneHeight = scene.size.height
        let hauteurMin = max(20, sceneHeight * hauteurMinRatio)
        let hauteurMax = max(hauteurMin, sceneHeight * hauteurMaxRatio)
        
        let maxTargetHeight = scene.size.height * 0.15
        let minTargetHeight = max(20, scene.size.height * hauteurMinRatio)
        let targetHeight = CGFloat.random(in: minTargetHeight...maxTargetHeight)
        let nativeSize = terrainTexture.size()
        let uniformScale = targetHeight / nativeSize.height
        bloc.setScale(uniformScale)
        bloc.anchorPoint = CGPoint(x: 0, y: 0)
        bloc.position.y = baseY
        
        // Recreate static physics body with the visually scaled size
        let body = SKPhysicsBody(rectangleOf: CGSize(width: bloc.size.width, height: targetHeight), center: CGPoint(x: bloc.size.width/2, y: targetHeight/2))
        body.isDynamic = false
        body.affectedByGravity = false
        if let physicsCategoryGround = (NSClassFromString("GameScene") as? AnyObject.Type)?
            .value(forKeyPath: "PhysicsCategory.ground") as? UInt32 {
            body.categoryBitMask = physicsCategoryGround
            body.collisionBitMask = 0xFFFFFFFF
            body.contactTestBitMask = 0
        } else {
            body.categoryBitMask = 0x1 << 1
            body.collisionBitMask = 0xFFFFFFFF
            body.contactTestBitMask = 0
        }
        bloc.physicsBody = body
        
        // Place to the right of the farthest block
        let dernierMaxX = blocs.map { $0.position.x + $0.size.width }.max() ?? scene.frame.minX
        bloc.position.x = dernierMaxX
    }
}
