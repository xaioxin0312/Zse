# 迪联管家 → MergedGarage 的功能对照

范围为 Android 1.26.1211（28）与当前 Swift 源码。本文用「可见」表示截图中能直接读到的行为，用「声明」表示清单或配置中存在该名称。其余交互、字段含义和 iOS 方案均需验证。未运行 iOS 真机。

2026-12-26 续查结果见[报表、蓝牙、消息与场景](迪联管家-页面与状态映射.md)。已在雷电中核对同版本的动态界面，以下初版清单按名称推测的内容以续查记录为准。

## 先理解车辆首页

| 观察项 | 离线截图 dmqtt_current.png | 在线截图 dmqtt_home_top.png |
|---|---|---|
| 顶部 | MQTT 标记、HUD、车辆离线提示、去刷新 | MQTT 标记、HUD |
| 更新时间旁的来源 | 上次·云端 | 云端 |
| 车辆卡片 | 离线，卡片变暗，历史数值仍可读 | 云端在线，卡片正常显示 |
| 蓝牙 | 未连接 | 未连接 |
| 车辆状态 | 熄火、已锁车、车窗已关、车门已关 | 同样四项 |
| 临时下车 | 开关关闭 | 开关关闭 |
| 导航 | 车辆、蓝牙、消息、用户 | 同左，另可见车辆控制区域的「仅云端」选项 |

两张截图说明蓝牙未连接时仍能展示云端数据。离线时显示的锁车状态只代表最后一次上报。MQTT 标记在两张图中都存在，无法据此判断是否已连接。截图没有记录中间过程，不能断言点击某个按钮导致了两张图之间的变化。

「临时下车」说明写明可暂停蓝牙钥匙并到时恢复。暂停时长、提前取消、应用重启后的状态均未验证。扫码授权页（dmqtt_after_proxy_clear.png）可见生成中、失败提示、刷新和取消。该页与清单中 MQTT 扫码页的关系待核实。

## 导航与组件清单

来源为工作区 apk_manifest_components.json。以下列出全部 23 个 Activity，省略包名前缀。Activity 数量不能等同于页面数量，标签页、弹窗和嵌套视图需另计。除上文所见，功能归类均按名称推测。

| Android 声明 | iOS 对应或建议 | 尚需验证 |
|---|---|---|
| MainActivity | [首页](../Sources/UI/RootViewControllers.swift)已有标题和提示，建议承载车辆卡片 | 首次启动、空车库、切车 |
| CarManageActivity、CarKeyActivity、MoreControlActivity | 车辆详情、钥匙状态与能力说明 | 多车隔离、不可用状态 |
| ConnectionActivity、MqttQrScanActivity | 连接设置、扫码入口 | 连接类型、取消和失败后的页面状态 |
| HudActivity、HudSettingsActivity | 应用内大字显示与设置 | 方向、亮度、显示项目 |
| ReportActivity | Android 实测入口为消息 → 报表，iOS 可在车辆页增加同一入口 | 已核对空数据、六项汇总与七张趋势图，有数据时的聚合规则待查 |
| BleTuneActivity、BleDebugActivity、CloudDataActivity | 连接诊断，复用 Bluetooth 目录的监测能力 | 权限拒绝、断开、数据来源 |
| SceneListActivity、SceneEditActivity | 实测为用户 → 智能场景。手机编辑车机执行的规则，需与[手机本地自动化](../Sources/UI/AutomationViewController.swift)分开 | 已见空列表、新建页和条件选择。同步结果与生效状态待验证 |
| NotificationHostActivity、NoticeAppsActivity、MsgCategoryActivity | 应用内消息、通知偏好 | 分类、已读、角标；iOS 无通用跨应用通知读取能力 |
| KeepAliveActivity、WidgetButtonsActivity | 后台能力说明、组件偏好 | 用户可配项目、超时显示 |
| HelpActivity、DisclaimerActivity、AboutActivity、LogsActivity | 我的 → 支持、版本与脱敏诊断 | 日志保留、导出与清除 |

[AppCoordinator](../Sources/App/AppCoordinator.swift) 当前为首页、车辆、自动化、我的，其中车辆和我的为占位页。建议先保留这套导航，在首页展示摘要，车辆页放详情、报表与连接设置，我的页面增加消息入口。若要与 Android 导航完全一致，需另行决定自动化入口。

| 其他声明 | iOS 处理建议 |
|---|---|
| EntryHidden、EntryNormal | 两者指向 MainActivity，按同一首页计 |
| CoreService、A11yKeepAliveService、ServiceWatchdogReceiver、BootReceiver | 按前台恢复、系统许可的后台事件分别更新，不能承诺常驻 |
| HostedScanReceiver | 核实实际事件来源后再决定是否归入蓝牙模块 |
| NotificationService、NotificationMonitor | 限本应用通知与消息 |
| CarAppWidget、WidgetWakeReceiver | [WidgetKit](../Extensions/Widget/GarageWidgets.swift) 的时间线当前返回占位内容，需接入共享摘要 |
| FileProvider、InitializationProvider | 属于 Android 基础设施，按文件分享、初始化的实际需求处理 |

## 首页数据字典

对照 [Models.swift](../Sources/Core/Models.swift)。下表为展示语义，未确认 Android 存储字段或服务端字段。新增名称采用下方模拟数据的约定。

| 可见项目 | 现有 Swift 表达 | iOS 建议与边界 |
|---|---|---|
| 车型、车牌 | Vehicle.modelName、plateMasked | 使用稳定车辆 ID 关联，车牌默认遮挡 |
| 更新时间、上次·云端 | capturedAt、source、CloudCachedValue.origin | 分开记录上报时间、原始来源与本次是否读缓存。页面更新时间的真实含义待核实 |
| 云端在线、蓝牙未连接、MQTT 标记 | source 仅表达一个来源 | 三项独立表示，未证实的连接状态用 unknown |
| 电量、油量 | batteryPercent | 增加 fuelPercent，均为 0–100，缺失显示 — |
| 电量和油量下方的 km | rangeKm | 按版面暂定 electricRangeKm 和 fuelRangeKm；不自动求和，不将旧 rangeKm 强行归类 |
| 总里程、HEV 里程 | 缺 | odometerKm、hevKm，保留一位小数，HEV 统计口径待核实 |
| 总能耗 | EnergySample 仅有单个数值与单位 | 分列 kWhPer100Km、litersPer100Km，统计周期未知，不把异种单位相加 |
| 熄火、锁车、车窗、车门 | isLocked、doors | 补充 ignitionOn、windowsClosed、doorsClosed。汇总状态不能推出单门状态 |
| 临时下车 | 无直接对应 | 单独记录暂停状态和可选到期时间，不能从蓝牙断开推断暂停 |

## 本地数据与报表

assets_litepal.xml 声明 MqttLitePal 版本 10，列出六个模型。以下为待验证的业务归类，配置本身无法证明表名、列名、外键或实际写入。

| 模型 | 候选用途 | iOS 核实点 |
|---|---|---|
| CarInfo | 车辆资料 | Vehicle 与 VehicleSnapshot 的静态、动态字段划分 |
| CarChargeHistory | 充电历史 | 单次记录的起止时间、电量与单位 |
| CarCostHistory | 消耗或费用历史 | 先确认是能耗还是金额，再决定是否复用 EnergySample |
| ChetMsg、ChetFriend | 消息与联系人 | 是否对应消息标签、是否按账号隔离 |
| ReceiveInfo | 接收记录 | 内容类型、保留周期、是否参与首页展示 |

## iOS 首页验收样例

[模拟数据](dmqtt-home-examples.json) 是独立的展示层草案，数值与标识均为虚构，不能直接解码为现有 VehicleSnapshot。建议先让首页读样例，再用正式授权数据源替换。以下规则为 iOS 设计建议。

1. 首次无数据时，电量、油量、门窗与锁车状态都显示未知，不显示零或已锁车。
2. 云端在线且蓝牙断开时，显示两种续航与各自单位。MQTT 状态保持未知。
3. 切换到离线样例时保留同一车辆的数值与原上报时间，明确显示历史状态。刷新失败不覆盖原时间。
4. 切换到第二辆车时，清除上一辆车的历史提示和读数。真实的 0% 与缺失值应有不同显示。

[VehicleSnapshotCache](../Sources/Persistence/VehicleSnapshotCache.swift) 以车辆 ID 区分快照，[CloudDataCache](../Sources/Persistence/CloudDataCache.swift) 则保存写入时间与缓存标记。接入首页前需明确哪一处负责恢复快照，并检查切换账号和退出后的清理。HTTP 200 不能单独证明车辆数据变新。

## 优先补证

1. 对比同一次刷新前后页面的来源、上报时间和加载提示，核实刷新成功、无变化、失败三种行为。
2. 逐页记录报表、蓝牙、消息、用户、场景的实际入口和空状态，修正按组件名推测的归类。
3. 通过正式接口文档或脱敏导出核对续航定义、能耗周期和时间单位，再确定 Swift 字段及迁移规则。
