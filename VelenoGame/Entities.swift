import SpriteKit

// MARK: - Koridor yolu

struct CorridorPath {
    let points: [CGPoint]
    let lengths: [CGFloat]
    let total: CGFloat

    init(points: [CGPoint]) {
        self.points = points
        var ls: [CGFloat] = []
        for i in 0..<(points.count - 1) {
            ls.append(hypot(points[i + 1].x - points[i].x, points[i + 1].y - points[i].y))
        }
        lengths = ls
        total = ls.reduce(0, +)
    }

    /// Yolun başından `distance` kadar ilerideki nokta ve hareket yönü
    func sample(at distance: CGFloat) -> (point: CGPoint, direction: CGVector) {
        var remaining = max(0, distance)
        for i in 0..<lengths.count {
            let length = lengths[i]
            let a = points[i]
            let b = points[i + 1]
            if remaining <= length || i == lengths.count - 1 {
                let t = length > 0 ? min(remaining / length, 1) : 0
                let dir = length > 0 ? CGVector(dx: (b.x - a.x) / length, dy: (b.y - a.y) / length) : CGVector(dx: 1, dy: 0)
                return (CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t), dir)
            }
            remaining -= length
        }
        return (points.last ?? .zero, CGVector(dx: 1, dy: 0))
    }

    var cgPath: CGPath {
        let path = CGMutablePath()
        path.addLines(between: points)
        return path
    }
}

func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
    hypot(a.x - b.x, a.y - b.y)
}

// MARK: - Su canlısı

final class Creature: SKNode {
    let kind: CreatureKind
    var hp: Int
    var traveled: CGFloat = 0
    var slowTimer: TimeInterval = 0
    var stunTimer: TimeInterval = 0
    var satiety: CGFloat = 0
    var isEating = false
    var isAirborne = false
    var jumpClock: TimeInterval
    var isDying = false

    private let body = SKNode()
    private let sprite: SKLabelNode
    private let hpBar: SKSpriteNode
    private let satietyBar: SKSpriteNode
    private let shadow: SKShapeNode
    private let barWidth: CGFloat = 26

    init(kind: CreatureKind) {
        self.kind = kind
        self.hp = kind.hp
        self.jumpClock = Double.random(in: 0...1.5)

        sprite = SKLabelNode(text: kind.emoji)
        sprite.fontSize = kind.emojiSize
        sprite.verticalAlignmentMode = .center
        sprite.horizontalAlignmentMode = .center

        shadow = SKShapeNode(ellipseOf: CGSize(width: kind.emojiSize * 0.9, height: kind.emojiSize * 0.4))
        shadow.fillColor = UIColor.black.withAlphaComponent(0.3)
        shadow.strokeColor = .clear
        shadow.position = CGPoint(x: 0, y: -kind.emojiSize * 0.45)
        shadow.isHidden = true

        let bw: CGFloat = 26
        hpBar = SKSpriteNode(color: .systemGreen, size: CGSize(width: bw, height: 3))
        hpBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        hpBar.position = CGPoint(x: -bw / 2, y: kind.emojiSize * 0.65)

        satietyBar = SKSpriteNode(color: .systemPink, size: CGSize(width: 0, height: 3))
        satietyBar.anchorPoint = CGPoint(x: 0, y: 0.5)
        satietyBar.position = CGPoint(x: -bw / 2, y: kind.emojiSize * 0.65 + 5)

        super.init()
        addChild(shadow)
        body.addChild(sprite)
        addChild(body)
        if kind.hp > 1 { addChild(hpBar) }
        addChild(satietyBar)

        if kind == .ucanBalik {
            // kanat yerine iki küçük üçgen
            for side: CGFloat in [-1, 1] {
                let wing = SKShapeNode(path: {
                    let p = CGMutablePath()
                    p.move(to: .zero)
                    p.addLine(to: CGPoint(x: -4, y: 10 * side))
                    p.addLine(to: CGPoint(x: 6, y: 3 * side))
                    p.closeSubpath()
                    return p
                }())
                wing.fillColor = UIColor.white.withAlphaComponent(0.85)
                wing.strokeColor = .clear
                sprite.addChild(wing)
            }
        }
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) kullanılmıyor") }

    func face(direction: CGVector) {
        // Emoji balıklar sola bakar; sağa giderken aynala
        if direction.dx > 0.1 { sprite.xScale = -1 } else if direction.dx < -0.1 { sprite.xScale = 1 }
    }

    func setAirborne(_ airborne: Bool) {
        guard airborne != isAirborne else { return }
        isAirborne = airborne
        shadow.isHidden = !airborne
        body.removeAction(forKey: "jump")
        let action = SKAction.group([
            .moveTo(y: airborne ? 10 : 0, duration: 0.15),
            .scale(to: airborne ? 1.35 : 1.0, duration: 0.15),
        ])
        body.run(action, withKey: "jump")
    }

    func refreshBars() {
        hpBar.size.width = barWidth * CGFloat(max(hp, 0)) / CGFloat(kind.hp)
        satietyBar.size.width = barWidth * min(satiety / kind.satietyMax, 1)
    }
}

// MARK: - İnşa noktası ve olta kulesi

final class BuildSpot: SKNode {
    weak var tower: Tower?
    let ring: SKShapeNode

    init(position: CGPoint) {
        ring = SKShapeNode(circleOfRadius: 20)
        ring.strokeColor = UIColor.white.withAlphaComponent(0.55)
        ring.lineWidth = 2
        ring.fillColor = UIColor(red: 0.85, green: 0.78, blue: 0.55, alpha: 0.35)
        super.init()
        self.position = position
        addChild(ring)
        let plus = SKLabelNode(text: "+")
        plus.fontName = "AvenirNext-Bold"
        plus.fontSize = 18
        plus.fontColor = UIColor.white.withAlphaComponent(0.7)
        plus.verticalAlignmentMode = .center
        plus.name = "plus"
        addChild(plus)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) kullanılmıyor") }

    func setSelected(_ selected: Bool) {
        ring.strokeColor = selected ? .yellow : UIColor.white.withAlphaComponent(0.55)
        ring.lineWidth = selected ? 3 : 2
    }

    func setOccupied(_ occupied: Bool) {
        childNode(withName: "plus")?.isHidden = occupied
        ring.isHidden = occupied
    }
}

final class Tower: SKNode {
    let kind: TowerKind
    let spot: BuildSpot
    var cooldownLeft: TimeInterval = 0
    let rangeCircle: SKShapeNode
    private let rod: SKShapeNode

    init(kind: TowerKind, spot: BuildSpot) {
        self.kind = kind
        self.spot = spot

        rangeCircle = SKShapeNode(circleOfRadius: kind.range)
        rangeCircle.strokeColor = UIColor.white.withAlphaComponent(0.6)
        rangeCircle.fillColor = UIColor.white.withAlphaComponent(0.08)
        rangeCircle.lineWidth = 1.5
        rangeCircle.isHidden = true
        rangeCircle.zPosition = -1

        let rodPath = CGMutablePath()
        rodPath.move(to: .zero)
        rodPath.addLine(to: CGPoint(x: 0, y: 26))
        rod = SKShapeNode(path: rodPath)
        rod.strokeColor = UIColor(white: 0.15, alpha: 1)
        rod.lineWidth = 2.5

        super.init()
        position = spot.position

        let base = SKShapeNode(circleOfRadius: 18)
        base.fillColor = kind.color
        base.strokeColor = UIColor.white
        base.lineWidth = 2
        addChild(rangeCircle)
        addChild(base)
        addChild(rod)

        let label = SKLabelNode(text: kind.title)
        label.fontName = "AvenirNext-Bold"
        label.fontSize = 11
        label.fontColor = .white
        label.verticalAlignmentMode = .center
        addChild(label)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) kullanılmıyor") }

    /// Olta ucu (misinanın çıktığı nokta), sahne koordinatında değil kule koordinatında
    var tipOffset: CGPoint {
        CGPoint(x: 26 * -sin(rod.zRotation), y: 26 * cos(rod.zRotation))
    }

    func aim(at point: CGPoint) {
        let angle = atan2(point.y - position.y, point.x - position.x) - .pi / 2
        rod.zRotation = angle
    }
}

// MARK: - Yem (mermi) ve yem yığını

final class BaitShot {
    let node: SKShapeNode
    let line: SKShapeNode
    let tower: Tower
    weak var target: Creature?
    var position: CGPoint
    var lastTargetPosition: CGPoint

    init(tower: Tower, target: Creature, start: CGPoint) {
        self.tower = tower
        self.target = target
        self.position = start
        self.lastTargetPosition = target.position
        node = SKShapeNode(circleOfRadius: tower.kind == .jig ? 4 : 3)
        node.fillColor = tower.kind.color
        node.strokeColor = .white
        node.lineWidth = 1
        node.position = start
        line = SKShapeNode()
        line.strokeColor = UIColor.white.withAlphaComponent(0.55)
        line.lineWidth = 1
    }
}

final class BaitPile {
    let node: SKNode
    let position: CGPoint
    var timeLeft: TimeInterval

    init(position: CGPoint, duration: TimeInterval) {
        self.position = position
        self.timeLeft = duration
        node = SKNode()
        node.position = position
        let area = SKShapeNode(circleOfRadius: GameConfig.baitPileRadius)
        area.fillColor = UIColor(red: 0.9, green: 0.6, blue: 0.5, alpha: 0.18)
        area.strokeColor = UIColor(red: 1, green: 0.7, blue: 0.6, alpha: 0.5)
        area.lineWidth = 1.5
        node.addChild(area)
        for _ in 0..<7 {
            let crumb = SKShapeNode(circleOfRadius: CGFloat.random(in: 2...4))
            crumb.fillColor = UIColor(red: 0.85, green: 0.45, blue: 0.35, alpha: 1)
            crumb.strokeColor = .clear
            crumb.position = CGPoint(x: CGFloat.random(in: -14...14), y: CGFloat.random(in: -14...14))
            node.addChild(crumb)
        }
    }
}

// MARK: - Basit buton

final class ButtonNode: SKNode {
    let id: String
    private let background: SKShapeNode
    private let titleLabel: SKLabelNode
    private let subtitleLabel: SKLabelNode

    var isEnabled = true {
        didSet { alpha = isEnabled ? 1 : 0.4 }
    }

    init(id: String, title: String, subtitle: String? = nil, size: CGSize, color: UIColor) {
        self.id = id
        background = SKShapeNode(rectOf: size, cornerRadius: 10)
        background.fillColor = color
        background.strokeColor = UIColor.white.withAlphaComponent(0.8)
        background.lineWidth = 1.5

        titleLabel = SKLabelNode(text: title)
        titleLabel.fontName = "AvenirNext-Bold"
        titleLabel.fontSize = 15
        titleLabel.fontColor = .white
        titleLabel.verticalAlignmentMode = .center

        subtitleLabel = SKLabelNode(text: subtitle ?? "")
        subtitleLabel.fontName = "AvenirNext-DemiBold"
        subtitleLabel.fontSize = 12
        subtitleLabel.fontColor = UIColor.white.withAlphaComponent(0.9)
        subtitleLabel.verticalAlignmentMode = .center

        super.init()
        addChild(background)
        addChild(titleLabel)
        if subtitle != nil {
            titleLabel.position = CGPoint(x: 0, y: 8)
            subtitleLabel.position = CGPoint(x: 0, y: -10)
            addChild(subtitleLabel)
        }
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) kullanılmıyor") }

    func setTitle(_ title: String) { titleLabel.text = title }
    func setSubtitle(_ subtitle: String) { subtitleLabel.text = subtitle }
}
