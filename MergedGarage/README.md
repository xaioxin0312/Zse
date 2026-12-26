# MergedGarage 工程骨架

这是基于 UIKit 的可生成 Xcode 工程骨架。云端路由、响应映射、BLE 筛选条件、Beacon 参数、自动化策略都保留为显式点位，不依据静态字符串猜测接口或回调顺序。

## 文件结构

```text
MergedGarage/
├── project.yml
├── Config/{App.entitlements,Widget.entitlements}
├── Sources/
│   ├── App/{AppDelegate,SceneDelegate,AppCoordinator}.swift
│   ├── Core/{Models,GarageActivityAttributes}.swift
│   ├── Cloud/WatchProtocol/{WatchTypes,WatchPy,WatchCipher,WatchTransport,WatchApiClient,WatchSessionStore}.swift
│   ├── Cloud/{CloudAccountVehicleService,CloudNetworkClient,CloudTokenManager,CloudRequestModels}.swift
│   ├── Cloud/VehicleBusinessServiceContracts.swift
│   ├── Bluetooth/{BLEMonitor,BeaconMonitor,BluetoothPermissionCoordinator,RSSICollector}.swift
│   ├── Automation/{AutomationRuleEngine,DeviceAutomationBridge}.swift
│   ├── Persistence/{CloudDataCache,LocalStores,VehicleSnapshotCache,KeychainCredentialStore,FileDiagnosticLogStore}.swift
│   └── UI/{AutomationViewController,RootViewControllers}.swift
├── Extensions/Widget/GarageWidgets.swift
└── Scripts/build_ipa.sh
```

仓库级 CI workflow 位于 `.github/workflows/ios-ipa.yml`，不改变 App/Widget targets 或工程配置结构。

```text
.github/workflows/ios-ipa.yml
Sources/Cloud/{CloudAccountVehicleService,CloudNetworkClient,CloudTokenManager,CloudRequestModels}.swift
Sources/Persistence/CloudDataCache.swift
```

## 环境与运行

1. 在 macOS 安装 Xcode、命令行工具和 XcodeGen（2.38+）。
2. 在 `project.yml` 将两个 `PRODUCT_BUNDLE_IDENTIFIER` 换成自己的唯一 ID；在两个 entitlement 文件中将 App Group 换成开发者账号已启用的同一个 Group ID。
3. 在 Apple Developer/Xcode 中为主 App 和 Widget extension 启用一致的 App Group capability，并检查 Bluetooth/Location/Push 等能力与最终 profile 匹配。
4. 生成工程：`cd MergedGarage && xcodegen generate --spec project.yml`。
5. 打开 `MergedGarage.xcodeproj`，选择开发团队，先在 Simulator 编译/检查 UI，再在真机验证 CoreBluetooth/CoreLocation 和扩展行为。
6. 生成 Ad Hoc IPA：`TEAM_ID=ABCDE12345 EXPORT_METHOD=ad-hoc bash ./Scripts/build_ipa.sh`。将 `ABCDE12345` 换成实际 Team ID；目标设备 UDID 需包含在对应 profile。脚本调用 `xcodebuild archive` 和 `xcodebuild -exportArchive`，最后输出 IPA 与 SHA-256。
7. 免费开发团队的安装方式/有效期受当前 Apple 签名配置约束；Xcode 自动签名需要可用的开发者账号与 provisioning profile。签名设置变化时在 Xcode Organizer 检查导出日志。

## 当前 UI 方向

首页已切换为 iOS 16 兼容的半透明悬浮底栏：`UIVisualEffectView` 模糊材质、圆角连续曲线、轻边框、阴影和选中态高亮。四个入口为：首页、车辆、自动化、我的。首页使用车辆概览、连接状态和三项指标卡片，后续可以按截图、Figma 或文字意见继续调整。


车辆首页顶部图片使用 `UIImage(named: "vehicle_custom")`，未提供资源时回退到系统车图标。远程构建时可在 Xcode 的 `Assets.xcassets` 新增同名 Image Set，替换车辆图片而不用改 Swift 代码。


## WatchProtocol 接入

`Sources/Cloud/WatchProtocol` 已加入 Watch API 的 Swift 协议核心：AES-CBC、HMAC-SHA256、WatchPy 序列化、12 个 endpoint、业务响应解包和 HTTP `request` 外层。工程默认使用 `UnconfiguredWatchTransportCipher`，因为 Android 的 WBSK `CryptoTool` 是 native 传输层，需要单独实现 iOS 适配器后才会发送业务请求。

当前协议层不内置 VIN、token、requestSerial 或实际密钥；会话由 Keychain/业务适配器注入。生成工程时 `project.yml` 的 `Sources` 目录会递归包含新增文件。


仓库根目录的 `.github/workflows/ios-ipa.yml` 由 `workflow_dispatch` 手动触发：检出 → 安装 XcodeGen → 导入证书/profile/API key → `xcodegen generate` → `xcodebuild archive` → `xcodebuild -exportArchive` → 上传 Ad Hoc IPA artifact。

在仓库 Settings → Secrets and variables → Actions 配置这些 **Secrets**：

- `APPLE_TEAM_ID`：Apple Developer Team ID。
- `IOS_P12_BASE64`、`IOS_P12_PASSWORD`：Apple Distribution 证书导出的 `.p12` 的 Base64 内容和导出密码；不把 `.p12` 或密码提交到仓库。
- `APP_PROFILE_BASE64`、`WIDGET_PROFILE_BASE64`：分别匹配主 App / Widget Bundle ID、App Group 和 Ad Hoc 设备列表的 provisioning profile（原始 `.mobileprovision` 文件做 Base64）。
- `ASC_KEY_ID`、`ASC_ISSUER_ID`、`ASC_PRIVATE_KEY_BASE64`：用于 Xcode 自动签名/Provisioning 的 App Store Connect API Key ID、Issuer ID 和 `.p8` 私钥 Base64；API key 需有开发者资源管理权限。
- `CI_KEYCHAIN_PASSWORD`：runner 临时 keychain 的随机密码。

本地生成 Base64 可用 `base64 -i file.p12 | tr -d '\\n'`，profile 和 p8 同理；命令输出直接粘贴到 GitHub Secret，不写入仓库。workflow 将证书导入 runner 临时 keychain，Job 结束后 runner 会销毁。

### 远程签名易踩点

- 先把 `project.yml` 的 App/Widget Bundle ID 和两个 `.entitlements` 的 App Group 改成 Developer 账号中已注册的值；workflow 不改工程配置。App profile 与 Widget profile 的 App ID、Team ID、Group ID 都要各自匹配。
- Widget 是嵌入扩展，归档时主 App 和扩展都必须签名。主 App profile 不能替代 Widget profile；profile 的 App Group entitlement 与 `App.entitlements`、`Widget.entitlements` 必须一致。
- `CODE_SIGN_STYLE=Automatic` 仍需要证书、开发团队授权和有效 profile；工作流安装两份 profile 并用 App Store Connect API key 允许 Xcode 更新/选用 profiles。Team、Bundle ID 或 capability 改动后需重新生成对应 profile。
- Ad Hoc profile 必须包含目标设备 UDID；新设备要先加入 profile 并重新生成/安装 profile。证书过期、profile 到期/设备列表过旧、API key 权限/Issuer 不对都会导致 archive/export 签名失败。
- `xcodegen` 不会替你注册 App ID、App Group 或 entitlement。若报 entitlement/profile mismatch，先核对 Xcode archive 日志里主 App 与 Widget 的签名身份、App Groups、Bundle ID 和 profile；不要通过删除 entitlement 绕过校验。
- artifact 下载的是 Ad Hoc IPA，设备必须在 profile 设备列表里；这不等同于 App Store/TestFlight 发布。

## 点位回填

- `CloudAccountVehicleService.swift` / `CloudNetworkClient.swift`：HTTPS transport、车辆/快照/能耗请求协调、401 后单次 token refresh retry 和网络失败缓存回退已搭好；实际路由、鉴权适配器、DTO mapper 默认未配置，接口信息补齐前不会成功发出业务请求。
- `CloudTokenManager.swift` / `KeychainCredentialStore.swift`：Keychain 会话持久化、过期窗口刷新、401 触发一次刷新；refresh/login wire format 和 header 由 `CloudAuthenticationFlow` 待资料回填。
- `CloudRequestModels.swift` / `VehicleBusinessServiceContracts.swift`：车辆、能耗和控制请求意图，以及请求/响应映射、控制去重契约；实际字段、HTTP 方法和控制确认仍待实测样例。
- `CloudDataCache.swift`：车辆/快照/能耗业务缓存键哈希化；只在网络传输错误时返回标记为 `staleCache` 的旧数据，鉴权/HTTP/DTO 错误继续透出。
- `BLEMonitor.swift`：用户启动后的 CoreBluetooth 扫描、连接/断开、服务 UUID 只读发现和 RSSI 事件；后台无过滤扫描主动暂停，filtered scan 仍受 iOS 限制/节流，恢复标识不保证常驻。
- `BluetoothPermissionCoordinator.swift` / `AutomationViewController.swift`：蓝牙授权、关闭/不支持提示；Beacon When-In-Use 与 Always 请求先显示解释弹窗，拒绝时提供设置入口。系统授权弹窗由 CoreBluetooth/CoreLocation 在系统时机展示。
- `BeaconMonitor.swift`：权限门控的 ranging 和 Always-only 区域监测；initial region state 单独标记，初始状态快照不触发规则。UUID/major/minor/identifier 和事件时序待验证；不把后台区域监测等同后台持续 ranging。
- `RSSICollector.swift`：有界内存 RSSI 样本、节流和可选阈值 edge callback。阈值/稳定样本数默认 nil；规则自身显式 threshold 才会评估 RSSI edge。
- `AutomationRuleEngine.swift` / `DeviceAutomationBridge.swift`：规则按车辆 ID 绑定，检查数据时效与条件，做 RSSI false→true 边沿、冷却/去抖和持久化 attempt 状态。设备 UUID/region identifier 到 vehicleID 的 bridge closure 默认 nil；无映射就不投递自动动作。`requestLock` / `requestUnlock` 默认 dry-run/provider-not-configured，不向汽车发送指令。
- `FileDiagnosticLogStore.swift`：Application Support JSON 原子写入、本地容量上限、备份排除与敏感字段清理；日志不写设备 UUID/VIN/坐标/凭据。
- `GarageWidgets.swift`：从 App Group 共享容器读取经过脱敏的最新快照；当前 Widget 为占位展示，不输出实时车辆数据。
- `AppCoordinator.swift` / `RootViewControllers.swift`：根据 App A 真机截图、操作流程回填页面卡片、字体、色板、菜单入口和状态文案。

## 分阶段验收

1. **A 云端主线**：登录/登出与过期态 → 车辆列表/切换 → 缓存与云端状态 → 能耗/足迹/签到页面 → 统一控制的 UI 状态；先使用模拟 DTO，再接入经确认的接口合同。
2. **BLE 单独验证**：权限拒绝/允许 → 扫描列表 → RSSI 更新频率/排序 → 前后台切换 → 断连/恢复；随后用正式协议适配器验证连接状态，不在 UI 中模拟成功。
3. **Beacon**：先 When-In-Use ranging，再验证实际需求是否需要 Always/区域监测；记录 iOS 版本、设备型号、授权状态、进出区延迟和后台行为。
4. **自动化**：先只运行 `notifyOnly` / 日志模式；验证条件、重复事件、冷却与去抖；最后才接入经过独立确认的 action executor，并保留清晰停用入口。
5. **Widget / Live Activity**：App Group 快照读写、过期状态、刷新策略、系统终止后行为；只显示最近确认状态和时间，验证 push/update/Activity 生命周期。
6. **签名/安装**：主 App 与扩展 profile/entitlement 核验；Ad Hoc 安装、升级、卸载重装、不同设备兼容与 IPA 哈希记录。

## 静态分析证据

`Docs/static-business-analysis.md` 汇总 App A 的 14 个接口路径字面量、候选服务主机和 App B 的规则/近场字段名；`Docs/static-business-evidence.json` 包含提取文件 SHA-256、Mach-O 字节偏移和结构化匹配项。`Docs/StaticRouteCandidates.json` 是便于后续对照回填的候选清单，明确把 method、auth、DTO、BLE UUID 与阈值留为 null，`runtimeEnabled` 为 false；它不会被 Cloud service 加载。

`Docs/android-a-static-analysis.md` 与 `Docs/android-a-static-evidence.json` 是用户提供的 Android A APK 的静态分析结果；`Docs/StaticRouteCandidates.json` 已附上 APK 路径 DEX string index 与 iOS A 路径字面量交集。APK 中额外发现 `/app/auth/login`，以及 `Authorization`、`expiresAt`、token 字面量和 `https://dilinksuperappserver-cn.byd.auto`。这些只说明 APK 含相关字符串，尚未确认其如何用于实际登录请求或刷新会话。

- App A 看到实时状态 request/result、远控 submit/result、能耗、签到、唤醒、控制密码检查和定位等路径名称；实际 host 调用关系、method、body、鉴权、响应 schema、异步关联/时序未知。
- App B 看到规则类型、`proxAutoTriggersV1` / `proxAutoFollowUpV1`、`thresholdBm`、冷却、离开后状态和门控字段名；字段名不证明默认值或执行条件，不把 `RSSI -80` 一类孤立字面量当生产阈值。
- 因此报告只放在 Docs，没有写进请求配置、鉴权逻辑、BLE service/characteristic 或自动化动作。仍需脱敏正常请求/响应与真机规则操作记录。


新增内容只落在现有 `Sources/Bluetooth`、`Sources/Automation`、`Sources/Persistence` 和 `Sources/UI` 目录，并调整已有 UIKit 生命周期/导航以接上线下页面和前后台回调。`project.yml`、App/Widget targets、entitlements、Info.plist 生成属性、`.github/workflows/ios-ipa.yml` 和云端/网络/cache 源码均保持不变。

- `BLEMonitor`：central 由自动化页面的显式用户动作启动；保存发现设备、RSSI 和连接回调，仅做 service UUID 只读发现，不写 characteristic。CoreBluetooth 状态恢复 identifier 已设置，后台仍由 iOS 合并/节流/挂起调度。
- `BluetoothPermissionCoordinator`：蓝牙拒绝/关闭/不支持提示；Beacon When-In-Use/Always 请求先显示解释，再触发系统权限流程；拒绝时可去设置。
- `BeaconMonitor`：按授权门控 ranging/region；区域监测仅在 Always 时启动；多组 UUID/major/minor constraints 可分别停止，minor-only 配置会被拒绝；didDetermineState 初始快照标记为 `isInitialState`，规则桥不会当作真实 enter/exit。
- `RSSICollector`：有界的内存样本、采样节流和可选 threshold edge；阈值/稳定样本数默认为 nil。自动化阈值存放在每条规则里，仅在填写实测数值后生效。
- `AutomationRuleEngine`：规则按车辆 ID 绑定，检查数据时效和条件，做 RSSI false→true 边沿、冷却/去抖和持久化 attempt 状态。`requestLock` / `requestUnlock` 默认 dry-run/provider-not-configured，暂不对汽车发指令。
- `FileDiagnosticLogStore`：Application Support JSON，原子写入、条目上限、凭据字段脱敏、排除备份属性；清空/追加失败不更新内存缓存。

### 待真机回填

- `BLEMonitor` / `BeaconMonitor` 的 Service/Characteristic UUID、读写流程、时序、Beacon 标识与 RSSI 采样参数保持空缺。
- `DeviceAutomationBridge.vehicleIDForPeripheral`、`vehicleIDForRegion` 默认未设置；需结合应用里车辆选择/测试数据建立映射。
- `AutomationRuleEngine` 的 `vehicleID` 与 RSSI `RuleCondition.numericValue` 需明确设置；未绑定车辆、无阈值或状态数据过期时不会执行。
- `AutomationActionExecuting` 生产实现尚未装配；dry-run 只留下诊断结果，不向 BLE characteristic 写入，也不调用云端车控。


1. **BLE**：不要将后台扫描当持续发现。应用后台后暂停未过滤扫描；带已确认 service UUID 的扫描仍受系统扫描合并与调度限制。后台 central restoration 只用于系统恢复状态，不保证固定回调时间。首次 central 初始化触发 CoreBluetooth 系统蓝牙授权弹窗；用户拒绝后跳系统 Settings。
2. **Beacon**：When-In-Use 用于用户主动打开的 ranging；Always 只在用户启用后台区域事件且 Info.plist 文案已说明时申请。iOS 能调度 region enter/exit，但应用挂起/终止下的持续 ranging 不作保证；把 region 监测和 ranging 分开显示。
3. **事件可靠性**：`didDetermineState` 是区域状态快照，不触发进入/离开动作；只有实际 region callbacks 送入规则。规则只在数据时间有效、车辆绑定匹配、条件满足且冷却结束时执行。
4. **待实测参数**：UUID、major/minor、service/characteristic UUID、通信步骤、事件延迟、RSSI 门限与连续样本数均未给实际值，全部标记待实测回填。

追加自测：蓝牙未授权→授权→关闭、前后台切换与恢复；Beacon 权限拒绝/When-In-Use/Always、initial-state 与真实边界事件区分；相同 UUID 多约束启动/停止、重复 region identifier；RSSI 值无效/阈值为空/噪声往返；旧规则缺少 vehicleID 的解码兼容、启用规则车辆绑定校验、冷却持久化；诊断文件夹不可写、写入失败、clear 后重启及敏感字段脱敏。
