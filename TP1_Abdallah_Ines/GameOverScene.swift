import SpriteKit

final class GameOverScene: SKScene {
    private let loseImageName = "lose"
    private let buttonName = "rejouerButton"
    
    private func setupBackground() {
        let bg = SKSpriteNode(imageNamed: loseImageName)
        bg.zPosition = 0
        bg.position = CGPoint(x: frame.midX, y: frame.midY)
        // Scale to fill the scene while preserving aspect ratio
        let xScale = size.width / bg.size.width
        let yScale = size.height / bg.size.height
        let scale = max(xScale, yScale)
        bg.setScale(scale)
        addChild(bg)
    }
    
    override func didMove(to view: SKView) {
        setupBackground()
        setupGameOverLabel()
        setupReplayButton()
    }
    
    private func setupGameOverLabel() {
        let label = SKLabelNode(fontNamed: "HelveticaNeue-Bold")
        label.text = "GameOver"
        label.fontSize = 48
        label.fontColor = .white
        label.zPosition = 2
        label.position = CGPoint(x: frame.midX, y: frame.midY)
        addChild(label)
        
        // Rotation animation: rotate 360°, then wait 1s, rotate 360° again, then wait 1s, repeat forever
        let rotate = SKAction.rotate(byAngle: .pi * 2, duration: 1.0)
        let wait = SKAction.wait(forDuration: 1.0)
        let sequence = SKAction.sequence([rotate, wait, rotate, wait])
        label.run(SKAction.repeatForever(sequence))
    }
    
    private func setupReplayButton() {
        let buttonBackground = SKShapeNode(rectOf: CGSize(width: size.width * 0.4, height: 60), cornerRadius: 12)
        buttonBackground.name = buttonName
        buttonBackground.fillColor = .red
        buttonBackground.strokeColor = .white
        buttonBackground.lineWidth = 2
        buttonBackground.zPosition = 2
        buttonBackground.position = CGPoint(x: frame.midX, y: frame.midY - size.height * 0.2)

        let label = SKLabelNode(fontNamed: "HelveticaNeue-Bold")
        label.text = "Recommencer"
        label.fontSize = 24
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        label.zPosition = 3
        label.name = buttonName
        label.position = .zero

        buttonBackground.addChild(label)
        addChild(buttonBackground)
    }
    
    // macOS input handling
    override func mouseDown(with event: NSEvent) {
        let location = event.location(in: self)
        for node in nodes(at: location) {
            if node.name == buttonName || node.parent?.name == buttonName {
                handleReplay()
                break
            }
        }
    }
    
    private func handleReplay() {
        guard let view = self.view else { return }
        view.isPaused = false
        let newSize = view.bounds.size
        let newScene = GameScene(size: newSize)
        newScene.scaleMode = .aspectFill
        let transition = SKTransition.crossFade(withDuration: 0.4)
        view.presentScene(newScene, transition: transition)
    }
}

