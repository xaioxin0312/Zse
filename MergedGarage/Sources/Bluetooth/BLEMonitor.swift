import CoreBluetooth
import UIKit

struct BLEAdvertisement: Identifiable {
    var id: UUID { peripheral.identifier }
    let peripheral: CBPeripheral
    var name: String
    var rssi: Int
    var seenAt: Date
}
enum BLEConnectionState { case connecting(UUID), connected(UUID), failed(UUID, String), disconnected(UUID) }

/// All calls/callbacks on main. Central creation is deferred until user opt-in.
final class BLEMonitor: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    var onState: ((CBManagerState) -> Void)?
    var onAdvertisement: ((BLEAdvertisement) -> Void)?
    var onConnection: ((BLEConnectionState) -> Void)?
    var onDiscoveredServices: ((UUID, [CBUUID]) -> Void)?
    var onRSSI: ((UUID, Int) -> Void)?
    var onDiagnostic: ((String) -> Void)?
    private var central: CBCentralManager?
    private var latest: [UUID: BLEAdvertisement] = [:]
    private var retained: [UUID: CBPeripheral] = [:]
    private var desiredServices: [CBUUID]?
    private var wantsScan = false
    private var isAppActive = true
    var state: CBManagerState { central?.state ?? .unknown }
    var centralManager: CBCentralManager? { central }

    func activate() {
        if central == nil {
            // 【待真机实测回填】Use a unique, app-owned restoration identifier; background scans remain OS scheduled.
            central = CBCentralManager(delegate: self, queue: .main,
                options: [CBCentralManagerOptionRestoreIdentifierKey: "com.example.mergedgarage.ble.central"])
        }
    }
    func startScan(serviceUUIDs: [CBUUID]? = nil) {
        // 【待真机实测回填】service UUIDs; foreground may scan unfiltered.
        desiredServices = serviceUUIDs
        wantsScan = true
        activate()
        resumeScan()
    }
    private func resumeScan() {
        guard wantsScan, let central, central.state == .poweredOn else { return }
        guard isAppActive || !(desiredServices ?? []).isEmpty else {
            central.stopScan()
            onDiagnostic?("后台无过滤扫描已暂停；恢复行为受 iOS 调度影响")
            return
        }
        central.scanForPeripherals(withServices: desiredServices,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: isAppActive])
    }
    func applicationStateChanged(isActive: Bool) {
        isAppActive = isActive
        central?.stopScan()
        resumeScan()
    }
    func stopScan() { wantsScan = false; central?.stopScan() }
    func connect(_ peripheral: CBPeripheral) {
        guard let central, central.state == .poweredOn else { return }
        retained[peripheral.identifier] = peripheral
        peripheral.delegate = self
        onConnection?(.connecting(peripheral.identifier))
        central.connect(peripheral)
    }
    func disconnect(_ peripheral: CBPeripheral) { central?.cancelPeripheralConnection(peripheral) }
    func currentDevices() -> [BLEAdvertisement] {
        latest.values.filter { Date().timeIntervalSince($0.seenAt) < 60 }.sorted { $0.rssi > $1.rssi }
    }
    func readRSSI(_ peripheral: CBPeripheral) {
        // 【待真机实测回填】No background polling timer or assumed command sequence.
        guard peripheral.state == .connected else { return }
        peripheral.readRSSI()
    }
    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
        onDiagnostic?("CoreBluetooth restored prior central state; OS controls callback timing")
        if let restored = dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral] {
            for peripheral in restored { retained[peripheral.identifier] = peripheral; peripheral.delegate = self }
        }
    }
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        onState?(central.state)
        if central.state == .poweredOn { resumeScan() }
    }
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        onConnection?(.connected(peripheral.identifier))
        // 【待真机实测回填】Service/characteristic discovery & communication sequence.
        // No protocol writes, pairing material or vehicle commands are implemented here.
    }
    func discoverServices(_ uuids: [CBUUID], on peripheral: CBPeripheral) {
        guard !uuids.isEmpty, peripheral.state == .connected else { return }
        peripheral.discoverServices(uuids)
    }
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        retained[peripheral.identifier] = nil
        onConnection?(.failed(peripheral.identifier, "连接失败"))
    }
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        retained[peripheral.identifier] = nil
        onConnection?(.disconnected(peripheral.identifier))
    }
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil else { onDiagnostic?("服务发现失败"); return }
        onDiscoveredServices?(peripheral.identifier, peripheral.services?.map(\.uuid) ?? [])
    }
    func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        guard error == nil else { onDiagnostic?("RSSI 读取失败"); return }
        onRSSI?(peripheral.identifier, RSSI.intValue)
    }
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let item = BLEAdvertisement(peripheral: peripheral,
            name: peripheral.name ?? advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? "未命名设备",
            rssi: RSSI.intValue, seenAt: .now)
        latest = latest.filter { Date().timeIntervalSince($0.value.seenAt) < 60 }
        if latest.count >= 200 { latest.removeValue(forKey: latest.min { $0.value.seenAt < $1.value.seenAt }!.key) }
        latest[item.id] = item
        onAdvertisement?(item)
        onRSSI?(item.id, item.rssi)
    }
}
