import UIKit

@MainActor
final class FloatingTabBarController: UIViewController {
    private let viewControllers: [UIViewController]
    private let items: [(title: String, symbol: String)]
    private var selectedIndex = 0
    private let contentView = UIView()
    private let bar = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial))
    private let stack = UIStackView()
    private var buttons: [UIButton] = []

    init(viewControllers: [UIViewController], items: [(String, String)]) {
        self.viewControllers = viewControllers
        self.items = items
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        configureContent()
        configureBar()
        select(index: selectedIndex)
    }

    private func configureContent() {
        contentView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(contentView)
        NSLayoutConstraint.activate([
            contentView.topAnchor.constraint(equalTo: view.topAnchor),
            contentView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            contentView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private func configureBar() {
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.layer.cornerRadius = 28
        bar.layer.cornerCurve = .continuous
        bar.clipsToBounds = true
        bar.layer.borderWidth = 1
        bar.layer.borderColor = UIColor.white.withAlphaComponent(0.18).cgColor
        bar.layer.shadowColor = UIColor.black.cgColor
        bar.layer.shadowOpacity = 0.16
        bar.layer.shadowRadius = 18
        bar.layer.shadowOffset = CGSize(width: 0, height: 8)
        view.addSubview(bar)

        stack.axis = .horizontal
        stack.alignment = .fill
        stack.distribution = .fillEqually
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        bar.contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            bar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -18),
            bar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            bar.heightAnchor.constraint(equalToConstant: 72),
            stack.leadingAnchor.constraint(equalTo: bar.contentView.leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: bar.contentView.trailingAnchor, constant: -8),
            stack.topAnchor.constraint(equalTo: bar.contentView.topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: bar.contentView.bottomAnchor, constant: -8)
        ])

        for (index, item) in items.enumerated() {
            let button = UIButton(type: .system)
            button.tag = index
            button.setImage(UIImage(systemName: item.symbol), for: .normal)
            button.setTitle(item.title, for: .normal)
            button.titleLabel?.font = .systemFont(ofSize: 11, weight: .semibold)
            button.tintColor = .secondaryLabel
            button.setTitleColor(.secondaryLabel, for: .normal)
            button.configuration = .plain()
            button.configuration?.imagePadding = 4
            button.configuration?.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 4, bottom: 8, trailing: 4)
            button.addTarget(self, action: #selector(tabPressed(_:)), for: .touchUpInside)
            stack.addArrangedSubview(button)
            buttons.append(button)
        }
    }

    @objc private func tabPressed(_ sender: UIButton) {
        select(index: sender.tag)
    }

    private func select(index: Int) {
        guard viewControllers.indices.contains(index) else { return }
        if let current = viewControllers.indices.contains(selectedIndex) ? viewControllers[selectedIndex] : nil,
           current.parent === self {
            current.view.removeFromSuperview()
            current.removeFromParent()
        }
        let selected = viewControllers[index]
        addChild(selected)
        selected.view.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(selected.view)
        NSLayoutConstraint.activate([
            selected.view.topAnchor.constraint(equalTo: contentView.topAnchor),
            selected.view.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            selected.view.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            selected.view.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
        selected.didMove(toParent: self)
        selectedIndex = index
        for (buttonIndex, button) in buttons.enumerated() {
            let active = buttonIndex == index
            button.tintColor = active ? .label : .secondaryLabel
            button.setTitleColor(active ? .label : .secondaryLabel, for: .normal)
            button.backgroundColor = active ? UIColor.label.withAlphaComponent(0.14) : .clear
            button.layer.cornerRadius = 24
            button.layer.cornerCurve = .continuous
            button.layer.borderWidth = active ? 1 : 0
            button.layer.borderColor = active ? UIColor.white.withAlphaComponent(0.28).cgColor : nil
            button.configuration?.contentInsets = active
                ? NSDirectionalEdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14)
                : NSDirectionalEdgeInsets(top: 8, leading: 4, bottom: 8, trailing: 4)
        }
    }
}
