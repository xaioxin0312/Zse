import UIKit

@MainActor
final class AppEnvironment {
    let cloud: CloudAccountVehicleServicing
    let ble = BLEMonitor()
    let beacon = BeaconMonitor()
    let rssi = RSSICollector()
    let rules: AutomationRuleEngine
    let logs: FileDiagnosticLogStore
    let deviceAutomation: DeviceAutomationBridge

    init() {
        cloud = CloudAccountVehicleService(configuration: .unconfigured)
        let logStore = FileDiagnosticLogStore()
        logs = logStore
        rules = AutomationRuleEngine(store: UserDefaultsRuleStore(), log: logStore)
        deviceAutomation = DeviceAutomationBridge(ble: ble, beacon: beacon, rssi: rssi, rules: rules, logs: logStore)
    }
}

private enum GaragePalette {
    static let background = UIColor(red: 0.025, green: 0.028, blue: 0.045, alpha: 1)
    static let card = UIColor(red: 0.075, green: 0.085, blue: 0.115, alpha: 0.96)
    static let cardBorder = UIColor.white.withAlphaComponent(0.10)
    static let secondary = UIColor(red: 0.52, green: 0.56, blue: 0.66, alpha: 1)
    static let blue = UIColor(red: 0.18, green: 0.52, blue: 1, alpha: 1)
    static let green = UIColor(red: 0.12, green: 0.82, blue: 0.43, alpha: 1)
    static let cyan = UIColor(red: 0.10, green: 0.72, blue: 0.95, alpha: 1)
    static let orange = UIColor(red: 1, green: 0.62, blue: 0.08, alpha: 1)
}

private func makeLabel(_ text: String, size: CGFloat, weight: UIFont.Weight = .regular, color: UIColor = .white) -> UILabel {
    let label = UILabel()
    label.text = text
    label.font = .systemFont(ofSize: size, weight: weight)
    label.textColor = color
    return label
}

final class RingProgressView: UIView {
    private let track = CAShapeLayer()
    private let progress = CAShapeLayer()
    private let valueLabel = UILabel()
    private let titleLabel = UILabel()
    private var value: CGFloat
    private let accent: UIColor

    init(title: String, value: CGFloat, detail: String, accent: UIColor) {
        self.value = max(0, min(1, value))
        self.accent = accent
        super.init(frame: .zero)
        valueLabel.text = detail
        valueLabel.font = .systemFont(ofSize: 20, weight: .bold)
        valueLabel.textColor = .white
        valueLabel.textAlignment = .center
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 12, weight: .medium)
        titleLabel.textColor = GaragePalette.secondary
        titleLabel.textAlignment = .center
        addSubview(valueLabel)
        addSubview(titleLabel)
        track.fillColor = UIColor.clear.cgColor
        track.strokeColor = UIColor.white.withAlphaComponent(0.12).cgColor
        track.lineWidth = 8
        track.lineCap = .round
        progress.fillColor = UIColor.clear.cgColor
        progress.strokeColor = accent.cgColor
        progress.lineWidth = 8
        progress.lineCap = .round
        layer.addSublayer(track)
        layer.addSublayer(progress)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let diameter = min(bounds.width, bounds.height - 24)
        let center = CGPoint(x: bounds.midX, y: diameter / 2 + 2)
        let path = UIBezierPath(arcCenter: center, radius: max(1, diameter / 2 - 7), startAngle: -.pi / 2, endAngle: .pi * 1.5, clockwise: true).cgPath
        track.path = path
        progress.path = path
        progress.strokeEnd = value
        valueLabel.frame = CGRect(x: 4, y: center.y - 12, width: bounds.width - 8, height: 24)
        titleLabel.frame = CGRect(x: 0, y: diameter + 2, width: bounds.width, height: 20)
    }
}

final class HomeViewController: UIViewController {
    private let environment: AppEnvironment
    private let statusLabel = UILabel()

    init(environment: AppEnvironment) {
        self.environment = environment
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = GaragePalette.background
        title = "首页"
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.navigationBar.tintColor = .white
        navigationController?.navigationBar.titleTextAttributes = [.foregroundColor: UIColor.white]

        let scroll = UIScrollView()
        scroll.showsVerticalScrollIndicator = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let content = UIStackView()
        content.axis = .vertical
        content.spacing = 14
        content.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 18),
            content.leadingAnchor.constraint(equalTo: scroll.frameLayoutGuide.leadingAnchor, constant: 16),
            content.trailingAnchor.constraint(equalTo: scroll.frameLayoutGuide.trailingAnchor, constant: -16),
            content.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -110)
        ])

        let top = UIStackView(arrangedSubviews: [makeLabel("汉 DM-i", size: 26, weight: .bold), UIView(), makePill(text: "刚刚更新", color: GaragePalette.secondary)])
        top.alignment = .center
        content.addArrangedSubview(top)

        let hero = glassCard()
        let vehicleImage = UIImageView(image: UIImage(named: "vehicle_custom") ?? UIImage(systemName: "car.side.fill"))
        vehicleImage.tintColor = UIColor.white.withAlphaComponent(0.9)
        vehicleImage.contentMode = .scaleAspectFit
        vehicleImage.heightAnchor.constraint(equalToConstant: 178).isActive = true
        let heroBottom = UIStackView(arrangedSubviews: [makeLabel("综合续航", size: 14, color: GaragePalette.secondary), makeLabel("892", size: 45, weight: .bold), makeLabel("km", size: 18, color: GaragePalette.secondary)])
        heroBottom.alignment = .lastBaseline
        heroBottom.spacing = 6
        let energy = UIStackView(arrangedSubviews: [energyBar(title: "电量", value: "88%", distance: "106 km", progress: 0.88, color: GaragePalette.green), energyBar(title: "油量", value: "46%", distance: "786 km", progress: 0.46, color: GaragePalette.cyan)])
        energy.axis = .vertical
        energy.spacing = 10
        hero.addArrangedSubview(vehicleImage)
        hero.addArrangedSubview(heroBottom)
        hero.addArrangedSubview(energy)
        content.addArrangedSubview(hero)

        let tags = UIStackView(arrangedSubviews: [makePill(text: "● 已落锁", color: GaragePalette.green), makePill(text: "车内 22°C", color: GaragePalette.secondary), makePill(text: "已熄火", color: GaragePalette.secondary)])
        tags.spacing = 8
        content.addArrangedSubview(tags)

        let actions = UIStackView()
        actions.axis = .horizontal
        actions.spacing = 10
        actions.distribution = .fillEqually
        actions.addArrangedSubview(actionCard(symbol: "lock.fill", title: "解锁车门"))
        actions.addArrangedSubview(actionCard(symbol: "rectangle.split.3x1", title: "车窗控制"))
        actions.addArrangedSubview(actionCard(symbol: "light.max", title: "闪灯寻车"))
        actions.addArrangedSubview(actionCard(symbol: "car.side.fill", title: "开启后备箱"))
        content.addArrangedSubview(actions)

        let lower = UIStackView()
        lower.axis = .horizontal
        lower.spacing = 10
        lower.distribution = .fillEqually
        lower.addArrangedSubview(infoCard(symbol: "wind", title: "远程空调", detail: "25 分钟", color: GaragePalette.blue))
        lower.addArrangedSubview(infoCard(symbol: "gauge.with.dots.needle.67percent", title: "胎压与车门", detail: "四门已关 · 正常", color: GaragePalette.green))
        content.addArrangedSubview(lower)

        let statusCard = glassCard()
        statusLabel.text = "云端账号、车辆接口和 WBSK 传输适配器待配置"
        statusLabel.numberOfLines = 0
        statusLabel.font = .systemFont(ofSize: 13, weight: .medium)
        statusLabel.textColor = GaragePalette.secondary
        statusCard.addArrangedSubview(makeLabel("车辆状态", size: 16, weight: .semibold))
        statusCard.addArrangedSubview(statusLabel)
        content.addArrangedSubview(statusCard)
        _ = environment
    }

    private func glassCard() -> UIStackView {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.isLayoutMarginsRelativeArrangement = true
        stack.layoutMargins = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        stack.backgroundColor = GaragePalette.card
        stack.layer.cornerRadius = 24
        stack.layer.cornerCurve = .continuous
        stack.layer.borderWidth = 1
        stack.layer.borderColor = GaragePalette.cardBorder.cgColor
        return stack
    }

    private func makePill(text: String, color: UIColor) -> UIView {
        let label = makeLabel(text, size: 13, weight: .semibold, color: color)
        let wrapper = UIStackView(arrangedSubviews: [label])
        wrapper.isLayoutMarginsRelativeArrangement = true
        wrapper.layoutMargins = UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
        wrapper.backgroundColor = color.withAlphaComponent(0.10)
        wrapper.layer.cornerRadius = 16
        wrapper.layer.cornerCurve = .continuous
        wrapper.layer.borderWidth = 1
        wrapper.layer.borderColor = color.withAlphaComponent(0.22).cgColor
        return wrapper
    }

    private func energyBar(title: String, value: String, distance: String, progress: CGFloat, color: UIColor) -> UIView {
        let valueLine = UIStackView(arrangedSubviews: [makeLabel(title, size: 14, color: color), makeLabel(value, size: 18, weight: .bold), makeLabel(distance, size: 14, color: GaragePalette.secondary), UIView()])
        valueLine.alignment = .center
        valueLine.spacing = 8
        let track = UIView()
        track.backgroundColor = UIColor.white.withAlphaComponent(0.10)
        track.layer.cornerRadius = 4
        track.heightAnchor.constraint(equalToConstant: 8).isActive = true
        let fill = UIView()
        fill.backgroundColor = color
        fill.layer.cornerRadius = 4
        fill.translatesAutoresizingMaskIntoConstraints = false
        track.addSubview(fill)
        NSLayoutConstraint.activate([
            fill.leadingAnchor.constraint(equalTo: track.leadingAnchor),
            fill.topAnchor.constraint(equalTo: track.topAnchor),
            fill.bottomAnchor.constraint(equalTo: track.bottomAnchor),
            fill.widthAnchor.constraint(equalTo: track.widthAnchor, multiplier: progress)
        ])
        let stack = UIStackView(arrangedSubviews: [valueLine, track])
        stack.axis = .vertical
        stack.spacing = 6
        return stack
    }

    private func actionCard(symbol: String, title: String) -> UIView {
        let icon = UIImageView(image: UIImage(systemName: symbol))
        icon.tintColor = .white
        icon.contentMode = .scaleAspectFit
        icon.heightAnchor.constraint(equalToConstant: 25).isActive = true
        let label = makeLabel(title, size: 12, weight: .medium)
        label.textAlignment = .center
        let stack = UIStackView(arrangedSubviews: [icon, label])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 8
        stack.isLayoutMarginsRelativeArrangement = true
        stack.layoutMargins = UIEdgeInsets(top: 15, left: 4, bottom: 15, right: 4)
        stack.backgroundColor = GaragePalette.card
        stack.layer.cornerRadius = 18
        stack.layer.borderWidth = 1
        stack.layer.borderColor = GaragePalette.cardBorder.cgColor
        return stack
    }

    private func infoCard(symbol: String, title: String, detail: String, color: UIColor) -> UIView {
        let icon = UIImageView(image: UIImage(systemName: symbol))
        icon.tintColor = color
        icon.contentMode = .scaleAspectFit
        icon.widthAnchor.constraint(equalToConstant: 28).isActive = true
        let labels = UIStackView(arrangedSubviews: [makeLabel(title, size: 15, weight: .semibold), makeLabel(detail, size: 13, color: GaragePalette.secondary)])
        labels.axis = .vertical
        labels.spacing = 5
        let stack = UIStackView(arrangedSubviews: [icon, labels])
        stack.alignment = .center
        stack.spacing = 10
        stack.isLayoutMarginsRelativeArrangement = true
        stack.layoutMargins = UIEdgeInsets(top: 15, left: 14, bottom: 15, right: 14)
        stack.backgroundColor = GaragePalette.card
        stack.layer.cornerRadius = 20
        stack.layer.borderWidth = 1
        stack.layer.borderColor = GaragePalette.cardBorder.cgColor
        return stack
    }
}

final class VehicleViewController: UIViewController {
    private let pages: [(String, String, String)] = [
        ("胎压与车门", "状态正常", "四门四窗已关闭 · 已落锁"),
        ("车辆状态", "四轮信息", "左前轮 2.50 bar · 右前轮 2.50 bar\n左后轮 2.40 bar · 右后轮 2.40 bar"),
        ("车窗与天窗", "全部已关", "车窗、天窗和后备箱状态"),
        ("能耗曲线", "行动足迹", "近 50 km 能耗和历史里程")
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "车辆"
        view.backgroundColor = GaragePalette.background
        let scroll = UIScrollView()
        scroll.isPagingEnabled = true
        scroll.showsHorizontalScrollIndicator = false
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12)
        ])
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -16),
            stack.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor)
        ])
        for page in pages {
            let card = makeCard(title: page.0, subtitle: page.1, detail: page.2)
            card.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -32).isActive = true
            stack.addArrangedSubview(card)
        }
    }

    private func makeCard(title: String, subtitle: String, detail: String) -> UIView {
        let card = UIStackView()
        card.axis = .vertical
        card.spacing = 16
        card.alignment = .leading
        card.isLayoutMarginsRelativeArrangement = true
        card.layoutMargins = UIEdgeInsets(top: 24, left: 20, bottom: 24, right: 20)
        card.backgroundColor = GaragePalette.card
        card.layer.cornerRadius = 28
        card.layer.cornerCurve = .continuous
        card.layer.borderWidth = 1
        card.layer.borderColor = GaragePalette.cardBorder.cgColor
        let icon = UIImageView(image: UIImage(systemName: title.contains("胎压") ? "gauge.with.dots.needle.67percent" : title.contains("能耗") ? "chart.line.uptrend.xyaxis" : "car.side.fill"))
        icon.tintColor = GaragePalette.green
        icon.widthAnchor.constraint(equalToConstant: 42).isActive = true
        icon.heightAnchor.constraint(equalToConstant: 42).isActive = true
        let body = makeLabel(detail, size: 17, color: GaragePalette.secondary)
        body.numberOfLines = 0
        card.addArrangedSubview(icon)
        card.addArrangedSubview(makeLabel(title, size: 28, weight: .bold))
        card.addArrangedSubview(makePill(text: subtitle, color: GaragePalette.green))
        card.addArrangedSubview(body)
        return card
    }

    private func makePill(text: String, color: UIColor) -> UIView {
        let label = makeLabel(text, size: 13, weight: .semibold, color: color)
        let wrapper = UIStackView(arrangedSubviews: [label])
        wrapper.isLayoutMarginsRelativeArrangement = true
        wrapper.layoutMargins = UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
        wrapper.backgroundColor = color.withAlphaComponent(0.10)
        wrapper.layer.cornerRadius = 16
        wrapper.layer.cornerCurve = .continuous
        wrapper.layer.borderWidth = 1
        wrapper.layer.borderColor = color.withAlphaComponent(0.22).cgColor
        return wrapper
    }
}

final class PlaceholderViewController: UIViewController {
    private let details: String
    init(title: String, details: String) {
        self.details = details
        super.init(nibName: nil, bundle: nil)
        self.title = title
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = GaragePalette.background
        let label = makeLabel(details, size: 16, color: GaragePalette.secondary)
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            label.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            label.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24)
        ])
    }
}

private extension UIFont {
    func with(weight: UIFont.Weight) -> UIFont { UIFont.systemFont(ofSize: pointSize, weight: weight) }
}
