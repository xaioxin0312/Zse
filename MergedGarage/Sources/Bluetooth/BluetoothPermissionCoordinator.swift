import CoreBluetooth
import CoreLocation
import UIKit

/// Permission prompts are started only from explicit user actions.
/// 【待真机实测回填】Prompt sequence and explanatory copy should be checked on each supported iOS version.
@MainActor
final class BluetoothPermissionCoordinator {
    private let locationManager = CLLocationManager()
    private weak var presenter: UIViewController?

    init(presenter: UIViewController) { self.presenter = presenter }

    func requestBluetoothIfNeeded(central: CBCentralManager) {
        switch central.state {
        case .unauthorized:
            showSettingsPrompt(title: "需要蓝牙权限", message: "请在系统设置中允许附近设备访问。")
        case .poweredOff:
            showAlert(title: "蓝牙已关闭", message: "请先在系统控制中心或设置中开启蓝牙。")
        case .unsupported:
            showAlert(title: "设备不支持蓝牙", message: "此设备无法执行 BLE 功能。")
        case .unknown, .resetting, .poweredOn:
            break // Powered-on becomes available through the central manager state callback.
        @unknown default:
            break
        }
    }

    func requestBeaconWhenInUse() {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            showAlert(title: "Beacon 区域功能", message: "下一步将请求使用期间的位置权限，用于当前页面的 Beacon 测距。") { [weak self] in
                self?.locationManager.requestWhenInUseAuthorization()
            }
        case .denied, .restricted:
            showSettingsPrompt(title: "需要定位权限", message: "请在系统设置中允许使用期间的位置权限。")
        case .authorizedWhenInUse, .authorizedAlways:
            break
        @unknown default:
            break
        }
    }

    func requestBeaconAlwaysAfterExplanation() {
        switch locationManager.authorizationStatus {
        case .notDetermined:
            requestBeaconWhenInUse()
        case .authorizedWhenInUse:
            showAlert(title: "后台 Beacon 区域监测", message: "仅在明确启用后台区域事件时，才升级到始终允许的位置权限。系统可能随后显示二次确认。") { [weak self] in
                self?.locationManager.requestAlwaysAuthorization()
            }
        case .authorizedAlways:
            break
        case .denied, .restricted:
            showSettingsPrompt(title: "需要始终允许位置权限", message: "请在系统设置中检查位置权限；区域回调仍受系统调度与用户设置限制。")
        @unknown default:
            break
        }
    }

    private func showSettingsPrompt(title: String, message: String) {
        showAlert(title: title, message: message, actionTitle: "打开设置") {
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            UIApplication.shared.open(url)
        }
    }

    private func showAlert(title: String, message: String, actionTitle: String = "继续", action: (() -> Void)? = nil) {
        guard let presenter else { return }
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        alert.addAction(UIAlertAction(title: actionTitle, style: .default) { _ in action?() })
        presenter.present(alert, animated: true)
    }
}
