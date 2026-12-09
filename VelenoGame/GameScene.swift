import SpriteKit

/// Tek haritalık oynanabilir prototip.
/// Düzen (dikey ekran, 390x844): altta kontrol paneli, ortada su altı koridoru,
/// üstte su yüzeyinde duran tanrı ve koridorun sonundaki geçit.
final class GameScene: SKScene {

    // MARK: Harita

    private let corridor = CorridorPath(points: [
        CGPoint(x: -30, y: 160),
        CGPoint(x: 300, y: 160),
        CGPoint(x: 300, y: 300),
        CGPoint(x: 90, y: 300),
        CGPoint(x: 90, y: 450),
        CGPoint(x: 300, y: 450),
        CGPoint(x: 300, y: 600),
        CGPoint(x: 195, y: 600),
        CGPoint(x: 195, y: 725),
    ])

    private let spotPositions: [CGPoint] = [
        CGPoint(x: 60, y: 230), CGPoint(x: 150, y: 230), CGPoint(x: 230, y: 230), CGPoint(x: 355, y: 230),
        CGPoint(x: 30, y: 375), CGPoint(x: 160, y: 375), CGPoint(x: 240, y: 375), CGPoint(x: 330, y: 375),
        CGPoint(x: 60, y: 525), CGPoint(x: 150, y: 525), CGPoint(x: 230, y: 525), CGPoint(x: 355, y: 525),
        CGPoint(x: 115, y: 670), CGPoint(x: 275, y: 670),
    ]

    private let panelHeight: CGFloat = 110
    private let surfaceY: CGFloat = 745
    private let staffTip = CGPoint(x: 222, y: 822)
    private var fieldRect: CGRect { CGRect(x: 0, y: panelHeight + 5, width: size.width, height: surfaceY - panelHeight - 5) }

    // MARK: Düğümler

    private let world = SKNode()
    private let hud = SKNode()
    private let panel = SKNode()
    private var livesLabel = SKLabelNode()
    private var goldLabel = SKLabelNode()
    private var waveLabel = SKLabelNode()
    private var toastLabel = SKLabelNode()

    // MARK: Durum

    private enum Armed { case idle, lightning, bait }

    private var spots: [BuildSpot] = []
    private var towers: [Tower] = []
    private var creatures: [Creature] = []
    private var baits: [BaitShot] = []
    private var piles: [BaitPile] = []

    private var lives = GameConfig.startingLives
    private var gold = GameConfig.startingGold
    private var nextWaveIndex = 0
    private var waveInProgress = false
    private var spawnQueue: [(time: TimeInterval, kind: CreatureKind)] = []
    private var waveClock: TimeInterval = 0

    private var lightningCooldownLeft: TimeInterval = 0
    private var baitStock = GameConfig.baitStockMax
    private var baitRegenClock: TimeInterval = 0

    private var armed: Armed = .idle
    private weak var selectedSpot: BuildSpot?
    private weak var selectedTower: Tower?
    private var isGameOver = false
    private var lastUpdate: TimeInterval = 0

    // Panel butonları (her karede güncellenenler)
    private var lightningButton: ButtonNode?
    private var baitButton: ButtonNode?
    private var waveButton: ButtonNode?
    private var towerButtons: [(ButtonNode, TowerKind)] = []

    // MARK: Kurulum

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.04, green: 0.18, blue: 0.32, alpha: 1)
        resetGame()
    }

    private func resetGame() {
        removeAllChildren()
        world.removeAllChildren()
        hud.removeAllChildren()
        panel.removeAllChildren()
        spots = []
        towers = []
        creatures = []
        baits = []
        piles = []
        lives = GameConfig.startingLives
        gold = GameConfig.startingGold
        nextWaveIndex = 0
        waveInProgress = false
        spawnQueue = []
        waveClock = 0
        lightningCooldownLeft = 0
        baitStock = GameConfig.baitStockMax
        baitRegenClock = 0
        armed = .idle
        selectedSpot = nil
        selectedTower = nil
        isGameOver = false
        lastUpdate = 0

        world.removeAllActions()
        world.position = .zero
        addChild(world)
        hud.zPosition = 20
        addChild(hud)
        panel.zPosition = 20
        addChild(panel)

        buildBackground()
        buildCorridor()
        buildSpots()
        buildGodAndGate()
        buildHUD()
        refreshPanel()
        updateHUD()
        showToast("Kıyıya olta kur, sonra dalgayı başlat!")
    }

    private func buildBackground() {
        // derin su
        let deep = SKSpriteNode(color: UIColor(red: 0.05, green: 0.25, blue: 0.42, alpha: 1),
                                size: CGSize(width: size.width, height: surfaceY))
        deep.anchorPoint = .zero
        deep.zPosition = 0
        world.addChild(deep)

        // birkaç baloncuk/yosun süsü
        for _ in 0..<25 {
            let bubble = SKShapeNode(circleOfRadius: CGFloat.random(in: 1.5...4))
            bubble.strokeColor = UIColor.white.withAlphaComponent(0.25)
            bubble.fillColor = .clear
            bubble.position = CGPoint(x: CGFloat.random(in: 0...size.width),
                                      y: CGFloat.random(in: panelHeight...surfaceY))
            bubble.zPosition = 0.5
            world.addChild(bubble)
            let rise = SKAction.sequence([
                .moveBy(x: 0, y: 40, duration: Double.random(in: 3...6)),
                .moveBy(x: 0, y: -40, duration: 0),
            ])
            bubble.run(.repeatForever(rise))
        }

        // su yüzeyi
        let surface = SKSpriteNode(color: UIColor(red: 0.35, green: 0.75, blue: 0.90, alpha: 1),
                                   size: CGSize(width: size.width, height: size.height - surfaceY))
        surface.anchorPoint = .zero
        surface.position = CGPoint(x: 0, y: surfaceY)
        surface.zPosition = 1
        world.addChild(surface)

        let wavePath = CGMutablePath()
        wavePath.move(to: CGPoint(x: 0, y: surfaceY))
        var x: CGFloat = 0
        while x < size.width {
            wavePath.addQuadCurve(to: CGPoint(x: x + 20, y: surfaceY), control: CGPoint(x: x + 10, y: surfaceY + 6))
            x += 20
        }
        let waveLine = SKShapeNode(path: wavePath)
        waveLine.strokeColor = .white
        waveLine.lineWidth = 2
        waveLine.zPosition = 1.1
        world.addChild(waveLine)
        waveLine.run(.repeatForever(.sequence([.moveBy(x: 10, y: 0, duration: 1), .moveBy(x: -10, y: 0, duration: 1)])))
    }

    private func buildCorridor() {
        let edge = SKShapeNode(path: corridor.cgPath)
        edge.strokeColor = UIColor(red: 0.45, green: 0.38, blue: 0.25, alpha: 1)
        edge.lineWidth = 56
        edge.lineJoin = .round
        edge.lineCap = .round
        edge.zPosition = 1
        world.addChild(edge)

        let sand = SKShapeNode(path: corridor.cgPath)
        sand.strokeColor = UIColor(red: 0.80, green: 0.70, blue: 0.48, alpha: 1)
        sand.lineWidth = 46
        sand.lineJoin = .round
        sand.lineCap = .round
        sand.zPosition = 1.2
        world.addChild(sand)
    }

    private func buildSpots() {
        for p in spotPositions {
            let spot = BuildSpot(position: p)
            spot.zPosition = 2
            world.addChild(spot)
            spots.append(spot)
        }
    }

    private func buildGodAndGate() {
        // Geçit (koridorun sonu)
        let gateEnd = corridor.points.last ?? .zero
        let gate = SKShapeNode(rectOf: CGSize(width: 70, height: 22), cornerRadius: 6)
        gate.fillColor = UIColor(red: 0.95, green: 0.82, blue: 0.35, alpha: 1)
        gate.strokeColor = .white
        gate.lineWidth = 2
        gate.position = CGPoint(x: gateEnd.x, y: gateEnd.y + 6)
        gate.zPosition = 3
        world.addChild(gate)
        let gateLabel = SKLabelNode(text: "GEÇİT")
        gateLabel.fontName = "AvenirNext-Heavy"
        gateLabel.fontSize = 12
        gateLabel.fontColor = UIColor(red: 0.3, green: 0.2, blue: 0.05, alpha: 1)
        gateLabel.verticalAlignmentMode = .center
        gate.addChild(gateLabel)

        // Tanrı (placeholder şekiller)
        let god = SKNode()
        god.position = CGPoint(x: 195, y: 775)
        god.zPosition = 4
        world.addChild(god)

        let robePath = CGMutablePath()
        robePath.move(to: CGPoint(x: -18, y: 0))
        robePath.addLine(to: CGPoint(x: 18, y: 0))
        robePath.addLine(to: CGPoint(x: 6, y: 36))
        robePath.addLine(to: CGPoint(x: -6, y: 36))
        robePath.closeSubpath()
        let robe = SKShapeNode(path: robePath)
        robe.fillColor = UIColor(red: 0.15, green: 0.35, blue: 0.75, alpha: 1)
        robe.strokeColor = .white
        robe.lineWidth = 1.5
        god.addChild(robe)

        let head = SKShapeNode(circleOfRadius: 9)
        head.fillColor = UIColor(red: 0.95, green: 0.82, blue: 0.68, alpha: 1)
        head.strokeColor = .white
        head.position = CGPoint(x: 0, y: 45)
        god.addChild(head)

        let beard = SKShapeNode(circleOfRadius: 6)
        beard.fillColor = .white
        beard.strokeColor = .clear
        beard.position = CGPoint(x: 0, y: 39)
        god.addChild(beard)

        let staffPath = CGMutablePath()
        staffPath.move(to: CGPoint(x: 27, y: -2))
        staffPath.addLine(to: CGPoint(x: 27, y: 44))
        let staff = SKShapeNode(path: staffPath)
        staff.strokeColor = UIColor(red: 0.95, green: 0.80, blue: 0.30, alpha: 1)
        staff.lineWidth = 3
        god.addChild(staff)

        let bolt = SKLabelNode(text: "⚡")
        bolt.fontSize = 18
        bolt.verticalAlignmentMode = .center
        bolt.position = CGPoint(x: 27, y: 50)
        god.addChild(bolt)
        bolt.run(.repeatForever(.sequence([.fadeAlpha(to: 0.5, duration: 0.6), .fadeAlpha(to: 1, duration: 0.6)])))

        god.run(.repeatForever(.sequence([.moveBy(x: 0, y: 3, duration: 1.2), .moveBy(x: 0, y: -3, duration: 1.2)])))
    }

    private func buildHUD() {
        livesLabel = makeHUDLabel(alignment: .left)
        livesLabel.position = CGPoint(x: 12, y: size.height - 30)
        hud.addChild(livesLabel)

        goldLabel = makeHUDLabel(alignment: .right)
        goldLabel.position = CGPoint(x: size.width - 12, y: size.height - 30)
        hud.addChild(goldLabel)

        waveLabel = makeHUDLabel(alignment: .left)
        waveLabel.fontSize = 14
        waveLabel.position = CGPoint(x: 12, y: size.height - 54)
        hud.addChild(waveLabel)

        toastLabel = makeHUDLabel(alignment: .center)
        toastLabel.fontSize = 15
        toastLabel.position = CGPoint(x: size.width / 2, y: surfaceY - 40)
        toastLabel.alpha = 0
        hud.addChild(toastLabel)
    }

    private func makeHUDLabel(alignment: SKLabelHorizontalAlignmentMode) -> SKLabelNode {
        let label = SKLabelNode()
        label.fontName = "AvenirNext-Bold"
        label.fontSize = 18
        label.fontColor = .white
        label.horizontalAlignmentMode = alignment
        label.verticalAlignmentMode = .center
        return label
    }

    private func updateHUD() {
        livesLabel.text = "❤️ \(lives)"
        goldLabel.text = "🪙 \(gold)"
        let shownWave = waveInProgress ? nextWaveIndex : min(nextWaveIndex + 1, Waves.all.count)
        waveLabel.text = "Dalga \(shownWave)/\(Waves.all.count)"
    }

    private func showToast(_ text: String) {
        toastLabel.text = text
        toastLabel.removeAllActions()
        toastLabel.alpha = 1
        toastLabel.run(.sequence([.wait(forDuration: 2.2), .fadeOut(withDuration: 0.5)]))
    }

    // MARK: Panel

    private func refreshPanel() {
        panel.removeAllChildren()
        lightningButton = nil
        baitButton = nil
        waveButton = nil
        towerButtons = []

        let bg = SKSpriteNode(color: UIColor(red: 0.10, green: 0.10, blue: 0.16, alpha: 0.95),
                              size: CGSize(width: size.width, height: panelHeight))
        bg.anchorPoint = .zero
        panel.addChild(bg)

        let hint = SKLabelNode()
        hint.fontName = "AvenirNext-DemiBold"
        hint.fontSize = 13
        hint.fontColor = UIColor.white.withAlphaComponent(0.8)
        hint.position = CGPoint(x: size.width / 2, y: panelHeight - 18)
        hint.verticalAlignmentMode = .center
        panel.addChild(hint)

        let rowY: CGFloat = 45

        if armed != .idle {
            hint.text = armed == .lightning ? "Şimşek için koridora dokun" : "Yemi atmak için koridora dokun"
            let cancel = ButtonNode(id: "cancel", title: "İptal", size: CGSize(width: 140, height: 50),
                                    color: UIColor(white: 0.35, alpha: 1))
            cancel.position = CGPoint(x: size.width / 2, y: rowY)
            panel.addChild(cancel)
        } else if selectedSpot != nil {
            hint.text = "Olta seç (yem = mermi)"
            let kinds = TowerKind.allCases
            let w: CGFloat = 70
            let gap = (size.width - w * CGFloat(kinds.count)) / CGFloat(kinds.count + 1)
            for (i, kind) in kinds.enumerated() {
                let button = ButtonNode(id: "build", title: kind.title, subtitle: "🪙\(kind.cost)",
                                        size: CGSize(width: w, height: 58), color: kind.color.withAlphaComponent(0.85))
                button.position = CGPoint(x: gap + w / 2 + CGFloat(i) * (w + gap), y: rowY)
                button.name = kind.title
                panel.addChild(button)
                towerButtons.append((button, kind))
            }
        } else if let tower = selectedTower {
            let k = tower.kind
            hint.text = "\(k.title) · yem: \(k.baitName) · menzil \(Int(k.range))"
            let refund = Int(Double(k.cost) * GameConfig.sellRefundRate)
            let sell = ButtonNode(id: "sell", title: "Topla", subtitle: "+🪙\(refund)", size: CGSize(width: 140, height: 56),
                                  color: UIColor(red: 0.65, green: 0.30, blue: 0.20, alpha: 1))
            sell.position = CGPoint(x: size.width / 2 - 80, y: rowY)
            panel.addChild(sell)
            let close = ButtonNode(id: "close", title: "Kapat", size: CGSize(width: 140, height: 56),
                                   color: UIColor(white: 0.35, alpha: 1))
            close.position = CGPoint(x: size.width / 2 + 80, y: rowY)
            panel.addChild(close)
        } else {
            hint.text = "Boş bir noktaya dokunup olta kur"
            let w: CGFloat = 112
            let lb = ButtonNode(id: "lightning", title: "⚡ Şimşek", subtitle: "", size: CGSize(width: w, height: 58),
                                color: UIColor(red: 0.30, green: 0.30, blue: 0.75, alpha: 1))
            lb.position = CGPoint(x: 66, y: rowY)
            panel.addChild(lb)
            lightningButton = lb

            let bb = ButtonNode(id: "bait", title: "🪱 Yem at", subtitle: "", size: CGSize(width: w, height: 58),
                                color: UIColor(red: 0.70, green: 0.40, blue: 0.35, alpha: 1))
            bb.position = CGPoint(x: size.width / 2, y: rowY)
            panel.addChild(bb)
            baitButton = bb

            let wb = ButtonNode(id: "wave", title: "▶ Dalga", subtitle: "", size: CGSize(width: w, height: 58),
                                color: UIColor(red: 0.20, green: 0.55, blue: 0.35, alpha: 1))
            wb.position = CGPoint(x: size.width - 66, y: rowY)
            panel.addChild(wb)
            waveButton = wb
        }
        updateDynamicButtons()
    }

    private func updateDynamicButtons() {
        if let lb = lightningButton {
            if lightningCooldownLeft > 0 {
                lb.setSubtitle("\(Int(ceil(lightningCooldownLeft))) sn")
                lb.isEnabled = false
            } else {
                lb.setSubtitle("hazır")
                lb.isEnabled = true
            }
        }
        if let bb = baitButton {
            bb.setSubtitle("\(baitStock)/\(GameConfig.baitStockMax)")
            bb.isEnabled = baitStock > 0
        }
        if let wb = waveButton {
            if waveInProgress {
                wb.setSubtitle("sürüyor")
                wb.isEnabled = false
            } else {
                wb.setSubtitle("\(nextWaveIndex + 1)/\(Waves.all.count)")
                wb.isEnabled = nextWaveIndex < Waves.all.count
            }
        }
        for (button, kind) in towerButtons {
            button.isEnabled = gold >= kind.cost
        }
    }

    // MARK: Dokunma

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let p = touch.location(in: self)

        if let button = button(at: p) {
            handleButton(button)
            return
        }
        if isGameOver { return }

        let wp = touch.location(in: world)

        switch armed {
        case .lightning:
            if fieldRect.contains(wp) { castLightning(at: wp) }
            armed = .idle
            refreshPanel()
            return
        case .bait:
            if fieldRect.contains(wp) { throwBait(at: wp) }
            armed = .idle
            refreshPanel()
            return
        case .idle:
            break
        }

        clearSelection()
        if let tower = towers.first(where: { dist($0.position, wp) < 24 }) {
            selectedTower = tower
            tower.rangeCircle.isHidden = false
        } else if let spot = spots.first(where: { dist($0.position, wp) < 24 && $0.tower == nil }) {
            selectedSpot = spot
            spot.setSelected(true)
        }
        refreshPanel()
    }

    private func button(at point: CGPoint) -> ButtonNode? {
        for node in nodes(at: point) {
            var current: SKNode? = node
            while let n = current {
                if let b = n as? ButtonNode { return b }
                current = n.parent
            }
        }
        return nil
    }

    private func handleButton(_ button: ButtonNode) {
        guard button.isEnabled else { return }
        if isGameOver && button.id != "restart" { return }
        switch button.id {
        case "restart":
            resetGame()
        case "cancel":
            armed = .idle
            refreshPanel()
        case "close":
            clearSelection()
            refreshPanel()
        case "build":
            if let spot = selectedSpot, let kind = towerButtons.first(where: { $0.0 === button })?.1 {
                build(kind, on: spot)
            }
            clearSelection()
            refreshPanel()
        case "sell":
            if let tower = selectedTower { sell(tower) }
            clearSelection()
            refreshPanel()
        case "lightning":
            clearSelection()
            armed = .lightning
            refreshPanel()
        case "bait":
            clearSelection()
            armed = .bait
            refreshPanel()
        case "wave":
            startNextWave()
            refreshPanel()
        default:
            break
        }
    }

    private func clearSelection() {
        selectedSpot?.setSelected(false)
        selectedSpot = nil
        selectedTower?.rangeCircle.isHidden = true
        selectedTower = nil
    }

    // MARK: Kule kurma / toplama

    private func build(_ kind: TowerKind, on spot: BuildSpot) {
        guard gold >= kind.cost, spot.tower == nil else { return }
        gold -= kind.cost
        let tower = Tower(kind: kind, spot: spot)
        tower.zPosition = 6
        world.addChild(tower)
        towers.append(tower)
        spot.tower = tower
        spot.setOccupied(true)
        tower.setScale(0.2)
        tower.run(.scale(to: 1, duration: 0.15))
        updateHUD()
    }

    private func sell(_ tower: Tower) {
        gold += Int(Double(tower.kind.cost) * GameConfig.sellRefundRate)
        tower.spot.tower = nil
        tower.spot.setOccupied(false)
        towers.removeAll { $0 === tower }
        baits.filter { $0.tower === tower }.forEach { removeBait($0) }
        tower.removeFromParent()
        updateHUD()
    }

    // MARK: Dalgalar

    private func startNextWave() {
        guard !waveInProgress, nextWaveIndex < Waves.all.count else { return }
        var queue: [(time: TimeInterval, kind: CreatureKind)] = []
        for group in Waves.all[nextWaveIndex] {
            for i in 0..<group.count {
                queue.append((time: group.startDelay + Double(i) * group.interval, kind: group.kind))
            }
        }
        spawnQueue = queue.sorted { $0.time < $1.time }
        waveClock = 0
        nextWaveIndex += 1
        waveInProgress = true
        showToast("Dalga \(nextWaveIndex) geliyor!")
        updateHUD()
    }

    private func updateSpawns(_ dt: TimeInterval) {
        guard waveInProgress else { return }
        waveClock += dt
        while let first = spawnQueue.first, first.time <= waveClock {
            spawnQueue.removeFirst()
            spawn(first.kind)
        }
    }

    private func spawn(_ kind: CreatureKind) {
        let creature = Creature(kind: kind)
        creature.zPosition = 5
        let sample = corridor.sample(at: 0)
        creature.position = sample.point
        creature.face(direction: sample.direction)
        world.addChild(creature)
        creatures.append(creature)
    }

    private func checkWaveEnd() {
        guard waveInProgress, spawnQueue.isEmpty, creatures.isEmpty else { return }
        waveInProgress = false
        let bonus = GameConfig.waveBonus(waveNumber: nextWaveIndex)
        gold += bonus
        updateHUD()
        if nextWaveIndex >= Waves.all.count {
            endGame(won: true)
        } else {
            showToast("Dalga \(nextWaveIndex) bitti! +🪙\(bonus)")
        }
    }

    // MARK: Oyun döngüsü

    override func update(_ currentTime: TimeInterval) {
        let dt = lastUpdate == 0 ? 0 : min(currentTime - lastUpdate, 1.0 / 20.0)
        lastUpdate = currentTime
        guard !isGameOver, dt > 0 else { return }

        updateAbilities(dt)
        updateSpawns(dt)
        updatePiles(dt)
        updateCreatures(dt)
        updateTowers(dt)
        updateBaits(dt)
        checkWaveEnd()
        if isDemo { runDemo(dt) }
        updateDynamicButtons()
    }

    // MARK: Demo modu (yalnızca otomatik ekran görüntüsü testi için: "-demo" başlatma argümanı)

    private let isDemo = ProcessInfo.processInfo.arguments.contains("-demo")
    private var demoClock: TimeInterval = 0
    private var demoBaitThrown = false
    private let demoPlan: [(spot: Int, kind: TowerKind)] = [
        (1, .lrf), (2, .lrf), (6, .surf), (9, .jig), (5, .spin), (10, .aji), (13, .lrf), (12, .surf),
    ]

    private func runDemo(_ dt: TimeInterval) {
        demoClock += dt
        for step in demoPlan where spots[step.spot].tower == nil {
            if gold >= step.kind.cost { build(step.kind, on: spots[step.spot]) }
            break
        }
        if !waveInProgress && nextWaveIndex < Waves.all.count && demoClock > 1 {
            startNextWave()
        }
        let leaders = creatures.filter { !$0.isDying }.sorted { $0.traveled > $1.traveled }
        if !demoBaitThrown && demoClock > 6, let first = leaders.first {
            demoBaitThrown = true
            throwBait(at: first.position)
        }
        if lightningCooldownLeft <= 0 && leaders.count >= 4 && demoClock > 10 {
            castLightning(at: leaders[0].position)
        }
    }

    private func updateAbilities(_ dt: TimeInterval) {
        if lightningCooldownLeft > 0 { lightningCooldownLeft = max(0, lightningCooldownLeft - dt) }
        if baitStock < GameConfig.baitStockMax {
            baitRegenClock += dt
            if baitRegenClock >= GameConfig.baitRegenTime {
                baitRegenClock = 0
                baitStock += 1
            }
        } else {
            baitRegenClock = 0
        }
    }

    private func updateCreatures(_ dt: TimeInterval) {
        for creature in creatures where !creature.isDying {
            if creature.kind.jumps {
                creature.jumpClock += dt
                let cycle = creature.jumpClock.truncatingRemainder(dividingBy: 2.6)
                creature.setAirborne(cycle > 1.7 && !creature.isEating && creature.stunTimer <= 0)
            }

            if creature.stunTimer > 0 {
                creature.stunTimer -= dt
                continue
            }

            // yem yığınında mı?
            if piles.contains(where: { dist($0.position, creature.position) <= GameConfig.baitPileRadius }) {
                creature.isEating = true
                creature.satiety += CGFloat(dt)
                creature.refreshBars()
                if creature.satiety >= creature.kind.satietyMax {
                    burst(creature)
                }
                continue
            }
            creature.isEating = false

            if creature.slowTimer > 0 { creature.slowTimer -= dt }
            var speed = creature.kind.speed
            if creature.slowTimer > 0 { speed *= 0.55 }
            if creature.isAirborne { speed *= 1.3 }
            creature.traveled += speed * CGFloat(dt)

            if creature.traveled >= corridor.total {
                reachGate(creature)
                continue
            }
            let sample = corridor.sample(at: creature.traveled)
            creature.position = sample.point
            creature.face(direction: sample.direction)
        }
        creatures.removeAll { $0.isDying }
    }

    private func reachGate(_ creature: Creature) {
        creature.isDying = true
        creature.run(.sequence([.group([.fadeOut(withDuration: 0.2), .scale(to: 0.3, duration: 0.2)]), .removeFromParent()]))
        lives -= 1
        updateHUD()
        shakeWorld(intensity: 4)
        if lives <= 0 {
            lives = 0
            updateHUD()
            endGame(won: false)
        }
    }

    private func updateTowers(_ dt: TimeInterval) {
        for tower in towers {
            if tower.cooldownLeft > 0 { tower.cooldownLeft -= dt }
            guard tower.cooldownLeft <= 0 else { continue }

            // menzildeki, yakalanabilecek, en önde giden canlı
            let candidates = creatures.filter { c in
                !c.isDying
                    && dist(c.position, tower.position) <= tower.kind.range
                    && catchLevel(tower: tower.kind, creature: c.kind) != .never
                    && (!c.isAirborne || tower.kind.canHitAirborne)
            }
            guard let target = candidates.max(by: { $0.traveled < $1.traveled }) else { continue }

            tower.aim(at: target.position)
            tower.cooldownLeft = tower.kind.cooldown
            let tip = CGPoint(x: tower.position.x + tower.tipOffset.x, y: tower.position.y + tower.tipOffset.y)
            let bait = BaitShot(tower: tower, target: target, start: tip)
            bait.node.zPosition = 7
            bait.line.zPosition = 6.5
            world.addChild(bait.line)
            world.addChild(bait.node)
            baits.append(bait)
        }
    }

    private func updateBaits(_ dt: TimeInterval) {
        for bait in baits {
            if let target = bait.target, !target.isDying {
                bait.lastTargetPosition = target.position
            }
            let dest = bait.lastTargetPosition
            let d = dist(bait.position, dest)
            let step = bait.tower.kind.baitSpeed * CGFloat(dt)
            if d <= max(step, 6) {
                bait.position = dest
                resolve(bait)
                continue
            }
            bait.position.x += (dest.x - bait.position.x) / d * step
            bait.position.y += (dest.y - bait.position.y) / d * step
            bait.node.position = bait.position

            let tip = CGPoint(x: bait.tower.position.x + bait.tower.tipOffset.x,
                              y: bait.tower.position.y + bait.tower.tipOffset.y)
            let path = CGMutablePath()
            path.move(to: tip)
            path.addLine(to: bait.position)
            bait.line.path = path
        }
    }

    private func resolve(_ bait: BaitShot) {
        removeBait(bait)
        let kind = bait.tower.kind

        if kind.slowsArea {
            for c in creatures where !c.isDying && dist(c.position, bait.position) < 45 {
                c.slowTimer = 1.5
            }
            let flash = SKShapeNode(circleOfRadius: 45)
            flash.strokeColor = UIColor.yellow.withAlphaComponent(0.6)
            flash.fillColor = UIColor.yellow.withAlphaComponent(0.1)
            flash.position = bait.position
            flash.zPosition = 8
            world.addChild(flash)
            flash.run(.sequence([.group([.fadeOut(withDuration: 0.4), .scale(to: 1.2, duration: 0.4)]), .removeFromParent()]))
        }

        guard let target = bait.target, !target.isDying else { return }

        if target.isAirborne && !kind.canHitAirborne {
            floatText("kaçtı", at: target.position, color: UIColor.white.withAlphaComponent(0.7))
            return
        }

        let chance = catchLevel(tower: kind, creature: target.kind).chance
        if Double.random(in: 0..<1) < chance {
            target.hp -= kind.power
            target.refreshBars()
            if target.hp <= 0 {
                caught(target, by: bait.tower)
            } else {
                floatText("takıldı!", at: target.position, color: .yellow)
            }
        } else {
            floatText("kaçtı", at: target.position, color: UIColor.white.withAlphaComponent(0.7))
        }
    }

    private func removeBait(_ bait: BaitShot) {
        bait.node.removeFromParent()
        bait.line.removeFromParent()
        baits.removeAll { $0 === bait }
    }

    private func caught(_ creature: Creature, by tower: Tower) {
        creature.isDying = true
        gold += creature.kind.reward
        updateHUD()
        floatText("+\(creature.kind.reward)", at: creature.position, color: .yellow)
        creature.run(.sequence([
            .group([.move(to: tower.position, duration: 0.35), .scale(to: 0.2, duration: 0.35)]),
            .removeFromParent(),
        ]))
    }

    private func kill(_ creature: Creature, text: String) {
        creature.isDying = true
        gold += creature.kind.reward
        updateHUD()
        floatText("\(text) +\(creature.kind.reward)", at: creature.position, color: .yellow)
        creature.run(.sequence([
            .group([.scale(to: 1.8, duration: 0.2), .fadeOut(withDuration: 0.2)]),
            .removeFromParent(),
        ]))
    }

    // MARK: Yem atma

    private func throwBait(at point: CGPoint) {
        guard baitStock > 0 else { return }
        baitStock -= 1
        let start = CGPoint(x: 195, y: 800)
        let flying = SKShapeNode(circleOfRadius: 6)
        flying.fillColor = UIColor(red: 0.85, green: 0.45, blue: 0.35, alpha: 1)
        flying.strokeColor = .white
        flying.position = start
        flying.zPosition = 9
        world.addChild(flying)
        let duration = 0.45
        flying.run(.sequence([
            .group([
                .move(to: point, duration: duration),
                .sequence([.scale(to: 1.8, duration: duration / 2), .scale(to: 1, duration: duration / 2)]),
            ]),
            .removeFromParent(),
        ])) { [weak self] in
            self?.landBait(at: point)
        }
    }

    private func landBait(at point: CGPoint) {
        guard !isGameOver else { return }
        let pile = BaitPile(position: point, duration: GameConfig.baitPileDuration)
        pile.node.zPosition = 3
        world.addChild(pile.node)
        piles.append(pile)
    }

    private func updatePiles(_ dt: TimeInterval) {
        for pile in piles {
            pile.timeLeft -= dt
            pile.node.alpha = CGFloat(max(0.2, min(1, pile.timeLeft / 1.0)))
        }
        let expired = piles.filter { $0.timeLeft <= 0 }
        expired.forEach { $0.node.removeFromParent() }
        piles.removeAll { $0.timeLeft <= 0 }
    }

    private func burst(_ creature: Creature) {
        kill(creature, text: "Çatladı!")
        let pop = SKShapeNode(circleOfRadius: 14)
        pop.strokeColor = .systemPink
        pop.lineWidth = 3
        pop.position = creature.position
        pop.zPosition = 8
        world.addChild(pop)
        pop.run(.sequence([.group([.scale(to: 2.2, duration: 0.3), .fadeOut(withDuration: 0.3)]), .removeFromParent()]))
    }

    // MARK: Şimşek asası

    private func castLightning(at point: CGPoint) {
        guard lightningCooldownLeft <= 0 else { return }
        lightningCooldownLeft = GameConfig.lightningCooldown

        // zikzak şimşek
        let path = CGMutablePath()
        path.move(to: staffTip)
        let segments = 9
        for i in 1..<segments {
            let t = CGFloat(i) / CGFloat(segments)
            let x = staffTip.x + (point.x - staffTip.x) * t + CGFloat.random(in: -18...18)
            let y = staffTip.y + (point.y - staffTip.y) * t
            path.addLine(to: CGPoint(x: x, y: y))
        }
        path.addLine(to: point)

        let glow = SKShapeNode(path: path)
        glow.strokeColor = UIColor(red: 0.6, green: 0.8, blue: 1, alpha: 0.7)
        glow.lineWidth = 9
        glow.zPosition = 10
        let core = SKShapeNode(path: path)
        core.strokeColor = .white
        core.lineWidth = 3
        core.zPosition = 10.1
        world.addChild(glow)
        world.addChild(core)
        let fade = SKAction.sequence([.wait(forDuration: 0.12), .fadeOut(withDuration: 0.25), .removeFromParent()])
        glow.run(fade)
        core.run(fade)

        let blast = SKShapeNode(circleOfRadius: GameConfig.lightningRadius)
        blast.fillColor = UIColor(red: 0.7, green: 0.85, blue: 1, alpha: 0.35)
        blast.strokeColor = .white
        blast.lineWidth = 2
        blast.position = point
        blast.zPosition = 9
        world.addChild(blast)
        blast.setScale(0.3)
        blast.run(.sequence([.group([.scale(to: 1, duration: 0.15), .fadeOut(withDuration: 0.45)]), .removeFromParent()]))

        let flash = SKSpriteNode(color: .white, size: size)
        flash.anchorPoint = .zero
        flash.zPosition = 30
        flash.alpha = 0.45
        addChild(flash)
        flash.run(.sequence([.fadeOut(withDuration: 0.3), .removeFromParent()]))

        shakeWorld(intensity: 10)

        for c in creatures where !c.isDying && dist(c.position, point) <= GameConfig.lightningRadius {
            c.hp -= GameConfig.lightningDamage
            c.stunTimer = GameConfig.lightningStun
            c.refreshBars()
            if c.hp <= 0 {
                kill(c, text: "⚡")
            }
        }
    }

    private func shakeWorld(intensity: CGFloat) {
        world.removeAction(forKey: "shake")
        world.position = .zero
        var actions: [SKAction] = []
        for _ in 0..<6 {
            actions.append(.moveTo(x: CGFloat.random(in: -intensity...intensity), duration: 0.03))
            actions.append(.moveTo(y: CGFloat.random(in: -intensity...intensity), duration: 0.0))
        }
        actions.append(.move(to: .zero, duration: 0.03))
        world.run(.sequence(actions), withKey: "shake")
    }

    // MARK: Yardımcılar

    private func floatText(_ text: String, at point: CGPoint, color: UIColor) {
        let label = SKLabelNode(text: text)
        label.fontName = "AvenirNext-Bold"
        label.fontSize = 12
        label.fontColor = color
        label.position = CGPoint(x: point.x, y: point.y + 14)
        label.zPosition = 12
        world.addChild(label)
        label.run(.sequence([
            .group([.moveBy(x: 0, y: 22, duration: 0.6), .fadeOut(withDuration: 0.6)]),
            .removeFromParent(),
        ]))
    }

    // MARK: Oyun sonu

    private func endGame(won: Bool) {
        guard !isGameOver else { return }
        isGameOver = true
        armed = .idle
        clearSelection()

        let overlay = SKSpriteNode(color: UIColor.black.withAlphaComponent(0.65), size: size)
        overlay.anchorPoint = .zero
        overlay.zPosition = 50
        addChild(overlay)

        let title = SKLabelNode(text: won ? "Geçit korundu!" : "Geçit düştü")
        title.fontName = "AvenirNext-Heavy"
        title.fontSize = 32
        title.fontColor = won ? .yellow : UIColor(red: 1, green: 0.5, blue: 0.5, alpha: 1)
        title.position = CGPoint(x: size.width / 2, y: size.height / 2 + 70)
        title.zPosition = 51
        addChild(title)

        let detail = SKLabelNode()
        detail.fontName = "AvenirNext-DemiBold"
        detail.fontSize = 18
        detail.fontColor = .white
        detail.position = CGPoint(x: size.width / 2, y: size.height / 2 + 25)
        detail.zPosition = 51
        if won {
            let stars = lives >= 18 ? 3 : (lives >= 10 ? 2 : 1)
            detail.text = String(repeating: "⭐️", count: stars) + "  Kalan can: \(lives)"
        } else {
            detail.text = "Dalga \(nextWaveIndex)/\(Waves.all.count)"
        }
        addChild(detail)

        let restart = ButtonNode(id: "restart", title: "Tekrar oyna", size: CGSize(width: 200, height: 56),
                                 color: UIColor(red: 0.20, green: 0.55, blue: 0.35, alpha: 1))
        restart.position = CGPoint(x: size.width / 2, y: size.height / 2 - 50)
        restart.zPosition = 52
        addChild(restart)
    }
}
