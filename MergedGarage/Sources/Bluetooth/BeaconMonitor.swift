import CoreLocation
import Foundation

struct BeaconObservation {
    let uuid: UUID
    let major: Int?
    let minor: Int?
    let rssi: Int
    let proximity: CLProximity
    let timestamp: Date
}
struct BeaconRegionState { let identifier: String; let inside: Bool; let updatedAt: Date; let isInitialState: Bool }

final class BeaconMonitor: NSObject, CLLocationManagerDelegate {
    var onAuthorization: ((CLAuthorizationStatus) -> Void)?
    var onObservation: (([BeaconObservation]) -> Void)?
    var onRegionEvent: ((BeaconRegionState) -> Void)?
    var onDiagnostic: ((String) -> Void)?
    private let manager = CLLocationManager()
    private var ranging: [UUID: [String: CLBeaconIdentityConstraint]] = [:]
    private var monitored: [String: CLBeaconRegion] = [:]
    override init() { super.init(); manager.delegate = self }

    var authorizationStatus: CLAuthorizationStatus { manager.authorizationStatus }
    var canRange: Bool {
        authorizationStatus == .authorizedAlways || authorizationStatus == .authorizedWhenInUse
    }
    func requestWhenInUseAuthorization() { manager.requestWhenInUseAuthorization() }
    func requestAlwaysAuthorization() { manager.requestAlwaysAuthorization() }

    @discardableResult
    func startRanging(uuid: UUID, identifier: String, major: CLBeaconMajorValue? = nil,
                      minor: CLBeaconMinorValue? = nil) -> Bool {
        guard canRange else { onDiagnostic?("Beacon ranging 未启动：位置权限未满足"); return false }
        // 【待真机实测回填】UUID/major/minor and observed ranging callback cadence.
        guard minor == nil || major != nil else {
            onDiagnostic?("minor 需同时提供 major")
            return false
        }
        let effective: CLBeaconIdentityConstraint
        if let major, let minor {
            effective = CLBeaconIdentityConstraint(uuid: uuid, major: major, minor: minor)
        } else if let major {
            effective = CLBeaconIdentityConstraint(uuid: uuid, major: major)
        } else {
            effective = CLBeaconIdentityConstraint(uuid: uuid)
        }
        let key = "\(major.map { String(describing: $0) } ?? "*"):\(minor.map { String(describing: $0) } ?? "*")"
        if let old = ranging[uuid]?[key] { manager.stopRangingBeacons(satisfying: old) }
        ranging[uuid, default: [:]][key] = effective
        manager.startRangingBeacons(satisfying: effective)
        return true
    }
    func stopRanging(uuid: UUID) {
        guard let entries = ranging.removeValue(forKey: uuid) else { return }
        for constraint in entries.values { manager.stopRangingBeacons(satisfying: constraint) }
    }
    @discardableResult
    func startRegionMonitoring(uuid: UUID, identifier: String) -> Bool {
        guard authorizationStatus == .authorizedAlways else {
            onDiagnostic?("Beacon 后台区域监测需 Always 授权；不自动升级权限")
            return false
        }
        guard CLLocationManager.isMonitoringAvailable(for: CLBeaconRegion.self),
              authorizationStatus != .denied, authorizationStatus != .restricted else { return false }
        // 【待真机实测回填】Region UUID/identifier, system limit, event timing and relaunch behavior.
        let region = CLBeaconRegion(uuid: uuid, identifier: identifier)
        region.notifyOnEntry = true; region.notifyOnExit = true; region.notifyEntryStateOnDisplay = true
        if let old = monitored.removeValue(forKey: identifier) {
            manager.stopMonitoring(for: old)
        } else if let restored = manager.monitoredRegions.first(where: { $0.identifier == identifier }) {
            manager.stopMonitoring(for: restored)
        }
        monitored[identifier] = region
        manager.startMonitoring(for: region)
        manager.requestState(for: region)
        return true
    }
    func stopRegionMonitoring(identifier: String) {
        if let region = monitored.removeValue(forKey: identifier) {
            manager.stopMonitoring(for: region)
        } else if let restored = manager.monitoredRegions.first(where: { $0.identifier == identifier }) {
            manager.stopMonitoring(for: restored)
        }
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        onAuthorization?(manager.authorizationStatus)
        if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted {
            for entries in ranging.values {
                for constraint in entries.values { manager.stopRangingBeacons(satisfying: constraint) }
            }
            ranging.removeAll()
            onDiagnostic?("位置权限不可用，Beacon ranging 已停止")
        }
    }
    func locationManager(_ manager: CLLocationManager, didRange beacons: [CLBeacon],
                         satisfying beaconConstraint: CLBeaconIdentityConstraint) {
        onObservation?(beacons.map {
            BeaconObservation(uuid: $0.uuid, major: $0.major.intValue, minor: $0.minor.intValue,
                              rssi: $0.rssi, proximity: $0.proximity, timestamp: .now)
        })
    }
    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        onRegionEvent?(BeaconRegionState(identifier: region.identifier, inside: true, updatedAt: .now, isInitialState: false))
    }
    func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        onRegionEvent?(BeaconRegionState(identifier: region.identifier, inside: false, updatedAt: .now, isInitialState: false))
    }
    func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion) {
        guard state != .unknown else { return }
        onRegionEvent?(BeaconRegionState(identifier: region.identifier, inside: state == .inside, updatedAt: .now, isInitialState: true))
    }
    func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        onDiagnostic?("区域监测失败：\(error.localizedDescription)")
    }
}
