import SpriteKit

final class GameOverScene: SKScene {
    private let loseImageName = "lose"
    private let buttonName = "rejouerButton"
    
    override func didMove(to view: SKView) {
        backgroundColor = .black
        setupLoseImage()
        setupGameOverLabel()
        setupReplayButton()
    }
    
    private func setupLoseImage() {
        let loseNode = SKSpriteNode(imageNamed: loseImageName)
        loseNode.zPosition = 1
        // Fit proportionally to a portion of the screen
        let targetWidth = size.width * 0.5
        let scale = targetWidth / loseNode.size.width
        loseNode.setScale(scale)
        loseNode.position = CGPoint(x: frame.midX, y: frame.midY + size.height * 0.15)
        addChild(loseNode)
    }
    
    private func setupGameOverLabel() {
        let label = SKLabelNode(fontNamed: "HelveticaNeue-Bold")
        label.text = "Game Over"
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
        let button = SKLabelNode(fontNamed: "HelveticaNeue")
        button.name = buttonName
        button.text = "Rejouer"
        button.fontSize = 32
        button.fontColor = .systemYellow
        button.zPosition = 2
        button.position = CGPoint(x: frame.midX, y: frame.midY - size.height * 0.2)
        addChild(button)
    }
    
    // macOS input handling
    override func mouseDown(with event: NSEvent) {
        let location = event.location(in: self)
        if let node = nodes(at: location).first(where: { $0.name == buttonName }) {
            handleReplay()
        }
    }
    
    private func handleReplay() {
        // Create a fresh GameScene and present it
        let newScene = GameScene(size: size)
        newScene.scaleMode = .aspectFill
        let transition = SKTransition.crossFade(withDuration: 0.5)
        self.view?.presentScene(newScene, transition: transition)
    }
}
