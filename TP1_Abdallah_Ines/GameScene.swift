//
//  GameScene.swift
//  GameTP1
//
//  Created by abdu on 28/01/2026.
//

import SpriteKit
import GameplayKit

private struct PhysicsCategory {
    static let none: UInt32      = 0
    static let rocket: UInt32    = 0x1 << 0
    static let ground: UInt32    = 0x1 << 1
    static let fireball: UInt32  = 0x1 << 2
    static let fuse: UInt32      = 0x1 << 3
    static let coin: UInt32      = 0x1 << 4
    static let cookie: UInt32    = 0x1 << 5
}

class GameScene: SKScene, SKPhysicsContactDelegate {
    
    private var label : SKLabelNode?
    private var spinnyNode : SKShapeNode?
    var rocket: SKSpriteNode!
    private var lastUpdateTime: TimeInterval = 0
    private var isMovingUp = false
    private var isMovingDown = false
    private var isMovingLeft = false
    private var isMovingRight = false
    private let moveSpeed: CGFloat = 300
    private let fuseeSpawnInterval: TimeInterval = 1.5
    private let fuseeSpeed: CGFloat = 220
    // Fireball configuration
    var fireballScale: CGFloat = 0.25 // Modifiez cette valeur pour changer la taille
    private let fireballSpeed: CGFloat = 500
    private var rocketFixedX: CGFloat = 0
    private let coinSpawnInterval: TimeInterval = 1.2
    private let coinSpeed: CGFloat = 220
    
    private var terrain: Terrain?

    private var score: Int = 0
    
    private var hearts: [SKSpriteNode] = []
    private var lives: Int = 3
    private var isGameOver = false
    private var rocketHitCooldown = false
    
    override func didMove(to view: SKView) {
        // Ensure the scene size matches the SKView size on first presentation
        if self.size != view.bounds.size {
            self.size = view.bounds.size
        }
        self.scaleMode = .aspectFill
        setBackground()
        lastUpdateTime = 0
        physicsWorld.gravity = CGVector(dx: 0, dy: -9.8)
        physicsWorld.contactDelegate = self
        createRocket()
        
        // Ensure no pre-placed terrain from .sks remains
        self.childNode(withName: "Terrain")?.removeFromParent()

        let terrain = Terrain()
        terrain.name = "Terrain"
        terrain.zPosition = -0.5
        terrain.setScale(1.0) // Force consistent scale across runs
        self.terrain = terrain
        addChild(terrain)
        terrain.creerTerrain(dans: self)
        terrain.vitesse = 220 // Ajustez cette valeur pour modifier la vitesse de défilement
        
        positionRocketOnLeft()
        score = 0
        updateScoreLabel()
        isGameOver = false
        
        // Hearts (lives) UI - top right
        lives = 3
        let heartTexture = SKTexture(imageNamed: "heart")
        let spacing: CGFloat = 8
        let heartSize = CGSize(width: 28, height: 28)
        hearts.forEach { $0.removeFromParent() }
        hearts.removeAll()
        for i in 0..<3 {
            let heart = SKSpriteNode(texture: heartTexture)
            heart.size = heartSize
            heart.zPosition = 100
            let x = frame.maxX - 16 - CGFloat(i) * (heartSize.width + spacing)
            let y = frame.maxY - 16
            heart.position = CGPoint(x: x, y: y)
            addChild(heart)
            hearts.append(heart)
        }
        
        self.removeAllActions()
        
        // Spawn fusee periodically from right to left
        let spawnAction = SKAction.run { [weak self] in
            self?.spawnFusee()
        }
        let waitAction = SKAction.wait(forDuration: fuseeSpawnInterval, withRange: fuseeSpawnInterval * 0.4)
        self.run(SKAction.repeatForever(SKAction.sequence([spawnAction, waitAction])))
        
        // Spawn coins periodically above the terrain
        let spawnCoinAction = SKAction.run { [weak self] in
            self?.spawnCoin()
        }
        let waitCoin = SKAction.wait(forDuration: coinSpawnInterval, withRange: coinSpawnInterval * 0.5)
        self.run(SKAction.repeatForever(SKAction.sequence([spawnCoinAction, waitCoin])))
        
        // Get label node from scene and store it for use later
        self.label = self.childNode(withName: "//helloLabel") as? SKLabelNode
        if let label = self.label {
            label.alpha = 0.0
            label.run(SKAction.fadeIn(withDuration: 2.0))
        }
        
        // Create shape node to use during mouse interaction
        let w = (self.size.width + self.size.height) * 0.05
        self.spinnyNode = SKShapeNode.init(rectOf: CGSize.init(width: w, height: w), cornerRadius: w * 0.3)
        
        if let spinnyNode = self.spinnyNode {
            spinnyNode.lineWidth = 2.5
            
            spinnyNode.run(SKAction.repeatForever(SKAction.rotate(byAngle: CGFloat(Double.pi), duration: 1)))
            spinnyNode.run(SKAction.sequence([SKAction.wait(forDuration: 0.5),
                                              SKAction.fadeOut(withDuration: 0.5),
                                              SKAction.removeFromParent()]))
        }
    }
    
    private func updateScoreLabel() {
        let scoreLabel: SKLabelNode
        if let existing = childNode(withName: "scoreLabel") as? SKLabelNode {
            scoreLabel = existing
        } else {
            let label = SKLabelNode(fontNamed: "HelveticaNeue-Bold")
            label.name = "scoreLabel"
            label.fontSize = 20
            label.fontColor = .white
            label.horizontalAlignmentMode = .left
            label.verticalAlignmentMode = .top
            label.position = CGPoint(x: frame.minX + 12, y: frame.maxY - 12)
            label.zPosition = 100
            addChild(label)
            scoreLabel = label
        }
        scoreLabel.text = "Score: \(score)"
    }
    
    func createRocket() {
        if let existing = childNode(withName: "Rocket") as? SKSpriteNode {
            // Remove any pre-placed Rocket from the .sks to avoid a duplicate centered sprite
            existing.removeFromParent()
        }

        let sprite = SKSpriteNode(imageNamed: "Rocket")
        sprite.name = "Rocket"
        sprite.zPosition = 0
        sprite.isHidden = true
        // Force exact dimensions for consistency across runs
        let targetSize = CGSize(width: 110, height: 150)
        sprite.size = targetSize
        addChild(sprite)
        // Physics on the scaled sprite
        let hitboxSize = CGSize(width: sprite.size.width * 0.9, height: sprite.size.height * 0.9)
        sprite.physicsBody = SKPhysicsBody(rectangleOf: hitboxSize)
        guard let body = sprite.physicsBody else { return }
        body.isDynamic = true
        body.affectedByGravity = false
        body.allowsRotation = false
        body.usesPreciseCollisionDetection = true
        body.linearDamping = 0.0
        body.angularDamping = 0.0
        body.categoryBitMask = PhysicsCategory.rocket
        body.collisionBitMask = PhysicsCategory.ground
        body.contactTestBitMask = PhysicsCategory.ground | PhysicsCategory.fuse
        self.rocket = sprite

        // Position immediately if terrain exists, otherwise set a provisional left-center position
        if self.terrain != nil {
            self.positionRocketOnLeft()
        } else {
            let halfWidth = sprite.frame.size.width / 2
            let x = self.frame.minX + halfWidth + 20
            let y = self.size.height * 0.5
            sprite.position = CGPoint(x: x, y: y)
            // Keep it hidden; it will be unhidden in positionRocketOnLeft() once terrain is ready
        }
    }
    
    func positionRocketOnLeft() {
        guard let rocket = rocket else { return }
        let margin: CGFloat = 20
        let rocketSize = rocket.frame.size
        let x = frame.minX + rocketSize.width / 2 + margin
        let groundTopY = frame.minY + (terrain?.blocs.map { $0.size.height }.max() ?? 0)
        let minY = groundTopY + rocketSize.height / 2 + 2
        // Center vertically if possible, but not below ground
        let desiredY = size.height * 0.5
        let y = max(minY, desiredY)
        rocketFixedX = x
        self.rocket.position = CGPoint(x: rocketFixedX, y: y)
        self.rocket.isHidden = false
    }
    
    func spawnFusee() {
        let fusee = SKSpriteNode(imageNamed: "fuse")
        fusee.setScale(0.25)
        fusee.zPosition = 9
        
        // Estimate ground top as max of current blocks' heights
        let maxGroundHeight = terrain?.blocs.map { $0.size.height }.max() ?? 0
        let groundTopY = frame.minY + maxGroundHeight
        let yMin = max(groundTopY + fusee.size.height / 2, frame.minY + fusee.size.height / 2)
        let yMax = frame.maxY - fusee.size.height / 2
        let y: CGFloat
           if yMin <= yMax {
               y = CGFloat.random(in: yMin...yMax)
           } else {
               // fallback : au moins rester dans l'écran
               y = frame.midY
               print("⚠️ spawnFusee: intervalle Y invalide (yMin=\(yMin), yMax=\(yMax))")
           }
        
        // Start at the right edge, move to the left edge, then remove
        let startX = frame.maxX + fusee.size.width / 2
        let endX = frame.minX - fusee.size.width / 2
        fusee.position = CGPoint(x: startX, y: y)
        
        // Physics for fuse (rectangular, precise)
        fusee.physicsBody = SKPhysicsBody(rectangleOf: fusee.size)
        fusee.physicsBody?.isDynamic = true
        fusee.physicsBody?.affectedByGravity = false
        fusee.physicsBody?.usesPreciseCollisionDetection = true
        fusee.physicsBody?.categoryBitMask = PhysicsCategory.fuse
        fusee.physicsBody?.collisionBitMask = 0 // no physical collision response
        fusee.physicsBody?.contactTestBitMask = PhysicsCategory.fireball | PhysicsCategory.rocket
        
        addChild(fusee)
        
        let distance = startX - endX
        let duration = TimeInterval(distance / fuseeSpeed)
        let move = SKAction.moveTo(x: endX, duration: duration)
        move.timingMode = .linear
        let remove = SKAction.removeFromParent()
        fusee.run(SKAction.sequence([move, remove]))
    }

    func spawnCoin() {
        let coin = SKSpriteNode(imageNamed: "coins")
        coin.setScale(0.25)
        coin.zPosition = 8

        // Height randomization similar to spawnFusee()
        let maxGroundHeight = terrain?.blocs.map { $0.size.height }.max() ?? 0
        let groundTopY = frame.minY + maxGroundHeight
        let yMin = max(groundTopY + coin.size.height / 2, frame.minY + coin.size.height / 2)
        let yMax = frame.maxY - coin.size.height / 2
        let y: CGFloat
        if yMin <= yMax {
            y = CGFloat.random(in: yMin...yMax)
        } else {
            // fallback: stay on screen
            y = frame.midY
            print("⚠️ spawnCoin: intervalle Y invalide (yMin=\(yMin), yMax=\(yMax))")
        }

        // Start at the right edge, move to the left edge, then remove
        let startX = frame.maxX + coin.size.width / 2
        let endX = frame.minX - coin.size.width / 2
        coin.position = CGPoint(x: startX, y: y)

        // Physics for coin: sensor-like body that only triggers contact
        coin.physicsBody = SKPhysicsBody(texture: coin.texture!, size: coin.size)
        coin.physicsBody?.isDynamic = false
        coin.physicsBody?.affectedByGravity = false
        coin.physicsBody?.categoryBitMask = PhysicsCategory.coin
        coin.physicsBody?.collisionBitMask = 0
        coin.physicsBody?.contactTestBitMask = PhysicsCategory.rocket

        addChild(coin)

        // Move left at coinSpeed and remove when off-screen
        let distance = startX - endX
        let duration = TimeInterval(distance / coinSpeed)
        let move = SKAction.moveTo(x: endX, duration: duration)
        move.timingMode = .linear
        let remove = SKAction.removeFromParent()
        coin.run(SKAction.sequence([move, remove]))
    }
    
    func spawnFireball() {
        let fireball = SKSpriteNode(imageNamed: "fireball")
        fireball.setScale(fireballScale)
        fireball.zPosition = 10
        
        // Position at the front (mouth) of the rocket
        let mouthOffset = CGPoint(x: rocket.frame.size.width/2, y: 0)
        let worldMouth = CGPoint(x: rocket.position.x + mouthOffset.x, y: rocket.position.y + mouthOffset.y)
        fireball.position = worldMouth
        
        // Physics: simple projectile that doesn't collide with rocket or ground
        fireball.physicsBody = SKPhysicsBody(texture: fireball.texture!, size: fireball.size)
        fireball.physicsBody?.isDynamic = true
        fireball.physicsBody?.affectedByGravity = false
        fireball.physicsBody?.categoryBitMask = PhysicsCategory.fireball
        fireball.physicsBody?.collisionBitMask = 0 // no physical collisions
        fireball.physicsBody?.contactTestBitMask = PhysicsCategory.fuse
        
        addChild(fireball)
        
        // Move to the right and remove when off-screen
        let endX = frame.maxX + fireball.size.width
        let distance = endX - fireball.position.x
        let duration = TimeInterval(distance / fireballSpeed)
        let move = SKAction.moveTo(x: endX, duration: duration)
        move.timingMode = .linear
        let remove = SKAction.removeFromParent()
        fireball.run(SKAction.sequence([move, remove]))
    }
    
    func spawnCookie() {
        let cookie = SKSpriteNode(imageNamed: "cookie")
        cookie.setScale(0.5)
        cookie.zPosition = 10

        // Spawn from the front of the rocket
        let mouthOffset = CGPoint(x: rocket.frame.size.width/2, y: 0)
        let start = CGPoint(x: rocket.position.x + mouthOffset.x, y: rocket.position.y + mouthOffset.y)
        cookie.position = start

        // Physics: dynamic and affected by gravity
        cookie.physicsBody = SKPhysicsBody(texture: cookie.texture!, size: cookie.size)
        cookie.physicsBody?.isDynamic = true
        cookie.physicsBody?.affectedByGravity = true
        cookie.physicsBody?.allowsRotation = true
        cookie.physicsBody?.linearDamping = 0.2
        cookie.physicsBody?.angularDamping = 0.2
        cookie.physicsBody?.categoryBitMask = PhysicsCategory.cookie
        cookie.physicsBody?.collisionBitMask = PhysicsCategory.ground
        cookie.physicsBody?.contactTestBitMask = PhysicsCategory.fuse

        addChild(cookie)

        // Give it an initial impulse to "launch" it to the right and slightly upward
        let impulse = CGVector(dx: 10.0, dy: 4.0)
        cookie.physicsBody?.applyImpulse(impulse)

        // Remove when far off screen to avoid buildup
        let lifetime: TimeInterval = 8
        cookie.run(.sequence([.wait(forDuration: lifetime), .removeFromParent()]))
    }
    
    private func showExplosion(at position: CGPoint) {
        let boom = SKSpriteNode(imageNamed: "boom")
        boom.zPosition = 20
        boom.setScale(0.25)
        boom.position = position
        addChild(boom)
        boom.run(.sequence([
            .wait(forDuration: 0.70),
            .removeFromParent()
        ]))
    }
    
    func setBackground() {
        // Remove any existing background node named "Background"
        self.childNode(withName: "Background")?.removeFromParent()
        let background = SKSpriteNode(imageNamed: "Image")
        background.name = "Background"
        background.zPosition = -1
        background.position = CGPoint(x: frame.midX, y: frame.midY)
        // Scale to fill while preserving aspect ratio
        let xScale = size.width / background.size.width
        let yScale = size.height / background.size.height
        let scale = max(xScale, yScale)
        background.setScale(scale)
        addChild(background)
    }
    
    func touchDown(atPoint pos : CGPoint) {
        if let n = self.spinnyNode?.copy() as! SKShapeNode? {
            n.position = pos
            n.strokeColor = SKColor.green
            self.addChild(n)
        }
    }
    
    func touchMoved(toPoint pos : CGPoint) {
        if let n = self.spinnyNode?.copy() as! SKShapeNode? {
            n.position = pos
            n.strokeColor = SKColor.blue
            self.addChild(n)
        }
    }
    
    func touchUp(atPoint pos : CGPoint) {
        if let n = self.spinnyNode?.copy() as! SKShapeNode? {
            n.position = pos
            n.strokeColor = SKColor.red
            self.addChild(n)
        }
    }
    
    override func mouseDown(with event: NSEvent) {
        self.touchDown(atPoint: event.location(in: self))
    }
    
    override func mouseDragged(with event: NSEvent) {
        self.touchMoved(toPoint: event.location(in: self))
    }
    
    override func mouseUp(with event: NSEvent) {
        self.touchUp(atPoint: event.location(in: self))
    }
    
    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 0x31:
            if let label = self.label {
                label.run(SKAction.init(named: "Pulse")!, withKey: "fadeInOut")
            }
        default:
            print("keyDown: \(event.characters!) keyCode: \(event.keyCode)")
        }
        
        switch event.charactersIgnoringModifiers?.lowercased() {
        case "z": // haut
            isMovingUp = true
        case "s": // bas
            isMovingDown = true
        case " ": // espace
            spawnFireball()
        case "m":
            spawnCookie()
        case "q": // gauche
            isMovingLeft = true
        case "d": // droite
            isMovingRight = true
        default:
            break
        }
    }
    
    override func keyUp(with event: NSEvent) {
        switch event.charactersIgnoringModifiers?.lowercased() {
        case "z": // haut
            isMovingUp = false
        case "s": // bas
            isMovingDown = false
        case "q":
            isMovingLeft = false
        case "d":
            isMovingRight = false
        default:
            break
        }
    }
    
    override func update(_ currentTime: TimeInterval) {
        // Called before each frame is rendered
        if isGameOver { return }
        let dt: CGFloat
        if lastUpdateTime == 0 {
            dt = 0
        } else {
            dt = CGFloat(currentTime - lastUpdateTime)
        }
        lastUpdateTime = currentTime
        
        // Physics-based control: set velocity instead of manually changing position
        var vy: CGFloat = 0
        if isMovingUp { vy += moveSpeed }
        if isMovingDown { vy -= moveSpeed }

        var vx: CGFloat = 0
        if isMovingLeft { vx -= moveSpeed }
        if isMovingRight { vx += moveSpeed }

        rocket.physicsBody?.velocity = CGVector(dx: vx, dy: vy)

        // Soft clamp to screen bounds to avoid leaving the visible area
        let halfHeight = rocket.frame.size.height / 2
        let halfWidth = rocket.frame.size.width / 2
        let minX = frame.minX + halfWidth
        let maxX = frame.maxX - halfWidth
        let minY = frame.minY + halfHeight
        let maxY = frame.maxY - halfHeight

        if rocket.position.x < minX {
            rocket.position.x = minX
            if let v = rocket.physicsBody?.velocity, v.dx < 0 { rocket.physicsBody?.velocity.dx = 0 }
        } else if rocket.position.x > maxX {
            rocket.position.x = maxX
            if let v = rocket.physicsBody?.velocity, v.dx > 0 { rocket.physicsBody?.velocity.dx = 0 }
        }

        if rocket.position.y < minY {
            rocket.position.y = minY
            if let v = rocket.physicsBody?.velocity, v.dy < 0 { rocket.physicsBody?.velocity.dy = 0 }
        } else if rocket.position.y > maxY {
            rocket.position.y = maxY
            if let v = rocket.physicsBody?.velocity, v.dy > 0 { rocket.physicsBody?.velocity.dy = 0 }
        }

        terrain?.avancerTerrain(deltaTime: TimeInterval(dt), in: self)
    }

    func didBegin(_ contact: SKPhysicsContact) {
        let a = contact.bodyA.categoryBitMask
        let b = contact.bodyB.categoryBitMask
        let mask = a | b

        if mask == (PhysicsCategory.fireball | PhysicsCategory.fuse) {
            // Identify the fuse node
            let fuseNode: SKNode?
            if a == PhysicsCategory.fuse {
                fuseNode = contact.bodyA.node
            } else if b == PhysicsCategory.fuse {
                fuseNode = contact.bodyB.node
            } else {
                fuseNode = nil
            }

            if let fuse = fuseNode {
                // Debounce scoring: only once per fuse
                if fuse.userData?[("scored")] as? Bool == true {
                    return
                } else {
                    if fuse.userData == nil { fuse.userData = NSMutableDictionary() }
                    fuse.userData?["scored"] = true
                }

                // Remove the fuse and score once
                fuse.removeFromParent()
                showExplosion(at: contact.contactPoint)
                score += 10
                updateScoreLabel()
            }
        }
        if mask == (PhysicsCategory.cookie | PhysicsCategory.fuse) {
            // Identify fuse and cookie nodes
            let fuseNode: SKNode?
            let cookieNode: SKNode?
            if a == PhysicsCategory.fuse {
                fuseNode = contact.bodyA.node
                cookieNode = contact.bodyB.node
            } else {
                fuseNode = contact.bodyB.node
                cookieNode = contact.bodyA.node
            }

            if let fuse = fuseNode {
                // Debounce scoring on the fuse
                if fuse.userData?[("scored")] as? Bool == true {
                    return
                } else {
                    if fuse.userData == nil { fuse.userData = NSMutableDictionary() }
                    fuse.userData?["scored"] = true
                }

                // Remove fuse once and optionally remove the cookie
                fuse.removeFromParent()
                cookieNode?.removeFromParent()

                showExplosion(at: contact.contactPoint)
                score += 10
                updateScoreLabel()
            }
        }
        if mask == (PhysicsCategory.rocket | PhysicsCategory.coin) {
            // Identify the coin node
            let coinNode: SKNode?
            if a == PhysicsCategory.coin {
                coinNode = contact.bodyA.node
            } else if b == PhysicsCategory.coin {
                coinNode = contact.bodyB.node
            } else {
                coinNode = nil
            }

            if let coin = coinNode {
                // Debounce scoring: only once per coin
                if coin.userData?[("scored")] as? Bool == true {
                    return
                } else {
                    if coin.userData == nil { coin.userData = NSMutableDictionary() }
                    coin.userData?["scored"] = true
                }

                // Remove the coin and add score once
                coin.removeFromParent()
                score += 5
                updateScoreLabel()
            }
        }
        if mask == (PhysicsCategory.rocket | PhysicsCategory.fuse) {
            // Debounce: handle only one collision within a short cooldown window
            if rocketHitCooldown {
                return
            }
            rocketHitCooldown = true

            // remove the fuse to avoid multiple hits
            if a == PhysicsCategory.fuse {
                contact.bodyA.node?.removeFromParent()
            } else if b == PhysicsCategory.fuse {
                contact.bodyB.node?.removeFromParent()
            }

            // lose one life: change the rightmost intact heart to broke
            if lives > 0 {
                lives -= 1
                if lives >= 0 && lives < hearts.count {
                    hearts[lives].texture = SKTexture(imageNamed: "broke")
                }
            }

            // Explosion effect at contact point
            showExplosion(at: contact.contactPoint)

            if lives <= 0 {
                triggerGameOver()
            }

            // Re-enable collision handling after a short cooldown
            let cooldown: TimeInterval = 0.3
            run(.sequence([
                .wait(forDuration: cooldown),
                .run { [weak self] in self?.rocketHitCooldown = false }
            ]))
        }
    }
    
    private func triggerGameOver() {
        guard !isGameOver else { return }
        isGameOver = true
        // Stop spawning actions and physics interactions
        self.removeAllActions()
        // self.isPaused = true
        // Present GameOverScene
        let gameOver = GameOverScene(size: self.size)
        gameOver.scaleMode = .aspectFill
        let transition = SKTransition.crossFade(withDuration: 0.5)
        self.view?.presentScene(gameOver, transition: transition)
    }
}


