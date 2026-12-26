import CoreBluetooth
import CoreLocation
import UIKit

final class AutomationViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let environment: AppEnvironment
    private var permission: BluetoothPermissionCoordinator!
    private let status = UILabel()
    private let deviceTable = UITableView(frame: .zero, style: .insetGrouped)
    private var devices: [BLEAdvertisement] = []

    init(environment: AppEnvironment) { self.environment = environment; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "自动化"
        view.backgroundColor = .systemGroupedBackground
        permission = BluetoothPermissionCoordinator(presenter: self)
        status.numberOfLines = 0
        status.textColor = .secondaryLabel
        status.text = "未启动扫描。蓝牙服务/特征、Beacon UUID、回调时序及 RSSI 阈值均【待真机实测回填】。"
        let scan = button("请求蓝牙权限并开始扫描") { [weak self] in self?.startBLE() }
        let stop = button("停止 BLE 扫描") { [weak self] in self?.environment.ble.stopScan(); self?.status.text = "扫描已停止。" }
        let whenInUse = button("启用期间 Beacon 测距权限") { [weak self] in self?.permission.requestBeaconWhenInUse() }
        let always = button("申请后台 Beacon 区域权限") { [weak self] in self?.permission.requestBeaconAlwaysAfterExplanation() }
        deviceTable.dataSource = self
        deviceTable.delegate = self
        deviceTable.heightAnchor.constraint(equalToConstant: 280).isActive = true
        let stack = UIStackView(arrangedSubviews: [status, scan, stop, whenInUse, always, deviceTable])
        stack.axis = .vertical; stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20)
        ])
        environment.ble.onState = { [weak self] state in
            guard let self else { return }
            self.status.text = "蓝牙状态：\(Self.bluetoothDescription(state))。扫描由用户控制；后台发现受系统节流/恢复调度影响。"
            if state == .unauthorized, let manager = self.environment.ble.centralManager {
                self.permission.requestBluetoothIfNeeded(central: manager)
            }
        }
        environment.ble.onAdvertisement = { [weak self] item in
            guard let self else { return }
            self.devices = self.devices.filter { Date().timeIntervalSince($0.seenAt) < 60 }
            if let index = self.devices.firstIndex(where: { $0.id == item.id }) { self.devices[index] = item }
            else { self.devices.append(item) }
            self.devices.sort { $0.rssi > $1.rssi }
            self.deviceTable.reloadData()
            self.status.text = "发现设备：\(item.name)；RSSI \(item.rssi) dBm；点选设备连接（特征值协议待实测回填）。"
        }
        environment.ble.onConnection = { [weak self] state in
            switch state {
            case .connecting: self?.status.text = "正在连接 BLE 设备；不执行特征值写入。"
            case .connected: self?.status.text = "BLE 已连接；通信协议点位待实测回填。"
            case .failed(_, let message): self?.status.text = "连接失败：\(message)"
            case .disconnected: self?.status.text = "BLE 已断开。"
            }
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { devices.count }
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let item = devices[indexPath.row]
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        cell.textLabel?.text = item.name
        cell.detailTextLabel?.text = "RSSI \(item.rssi) dBm · 点选连接"
        cell.accessoryType = .disclosureIndicator
        return cell
    }
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let item = devices[indexPath.row]
        environment.ble.connect(item.peripheral)
        status.text = "正在连接：\(item.name)；服务/特征通信不自动执行。"
    }

    private func startBLE() {
        environment.ble.activate()
        if let manager = environment.ble.centralManager { permission.requestBluetoothIfNeeded(central: manager) }
        environment.ble.startScan(serviceUUIDs: nil)
        status.text = "等待系统蓝牙状态；服务过滤器待实测回填。"
    }

    private func button(_ title: String, action: @escaping () -> Void) -> UIButton {
        var config = UIButton.Configuration.filled()
        config.title = title
        config.cornerStyle = .large
        let button = UIButton(configuration: config)
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return button
    }

    private static func bluetoothDescription(_ state: CBManagerState) -> String {
        switch state {
        case .unknown: return "未知"
        case .resetting: return "重置中"
        case .unsupported: return "不支持"
        case .unauthorized: return "未授权"
        case .poweredOff: return "已关闭"
        case .poweredOn: return "已开启"
        @unknown default: return "未知状态"
        }
    }
}
