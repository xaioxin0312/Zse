# A/B 通信与规则静态证据

## 结论与方法
这是路径字面量和业务元数据的证据清单，不是可运行的接口规格。未进行鉴权绕过、密钥提取、密码协议分析或二进制修改。
偏移为解压后的主可执行文件字节偏移，不是内存地址；哈希对应提取后的文件。
没有调用图/交叉引用和真机记录，故路径可能属于未使用、调试或历史代码；请求方法、字段对应关系与可用性均待验证。
业务字段只证明名称存在，不证明其语义、取值、条件优先级或阈值。

## App A
- Bundle：`com.byd.autosignin`；版本：2.3.0
- 可执行文件：`ipa-inspect/A/Payload/BYDAutoSignIn.app/BYDAutoSignIn`
- SHA-256：`d83e70c729ef101f0565a98e16da43b2337ce934ae646be2ceb193e1b195ff93`

### 主机名字面量（不代表当前运行配置）
| 候选值 | 状态 |
|---|---|
| `dilinksuperappserver-cn.byd.auto` | 【待真机实测回填】DNS/TLS/请求调用关系未证实 |

### 接口路径字面量
| 路径 | 文件偏移 | 验证状态 |
|---|---|---|
| `/app/auth/getAllListByUserId` | `0x11cf80` | 【待真机实测回填】method/body/response/调用关系 |
| `/club/sea/cRights/integral/user/user` | `0x11d160` | 【待真机实测回填】method/body/response/调用关系 |
| `/club/sea/commonUc/activity/sign/signIn` | `0x11d280` | 【待真机实测回填】method/body/response/调用关系 |
| `/control/rc/getStatusNow` | `0x11c280` | 【待真机实测回填】method/body/response/调用关系 |
| `/control/rc/remoteAwakeRequest` | `0x11c530` | 【待真机实测回填】method/body/response/调用关系 |
| `/control/rc/remoteControl` | `0x11c450` | 【待真机实测回填】method/body/response/调用关系 |
| `/control/rc/remoteControlResult` | `0x11c470` | 【待真机实测回填】method/body/response/调用关系 |
| `/control/smartCharge/homePage` | `0x11c2a0` | 【待真机实测回填】method/body/response/调用关系 |
| `/control/vehicleCommon/remotePowerOff` | `0x11c4e0` | 【待真机实测回填】method/body/response/调用关系 |
| `/vehicle/vehicleswitch/verifyControlPassword` | `0x11c550` | 【待真机实测回填】method/body/response/调用关系 |
| `/vehicleInfo/gps/locationRequestService` | `0x11c6c0` | 【待真机实测回填】method/body/response/调用关系 |
| `/vehicleInfo/vehicle/getEnergyConsumption` | `0x11c740` | 【待真机实测回填】method/body/response/调用关系 |
| `/vehicleInfo/vehicle/vehicleRealTimeRequest` | `0x11c220` | 【待真机实测回填】method/body/response/调用关系 |
| `/vehicleInfo/vehicle/vehicleRealTimeResult` | `0x11c250` | 【待真机实测回填】method/body/response/调用关系 |

### 精确匹配业务字段
| 字段 | 文件偏移 |
|---|---|
| `available_integral_sum` | `0x119d40` |
| `chargeGunConnectStatus` | `0x11c300` |
| `enabled` | `0x15cf54` |
| `leftFrontDoorLock` | `0x119c70` |
| `leftRearDoorLock` | `0x119cb0` |
| `rightFrontDoorLock` | `0x119c90` |
| `rightRearDoorLock` | `0x119cd0` |
| `vehicleBrand` | `0x15c7c8` |
| `vehicleImageURL` | `0x119e2c, 0x15cdb6` |
| `vehicleModel` | `0x119e12, 0x15cd9c` |
| `vehicleModelName` | `0x119ba0` |
| `vehiclePlate` | `0x119e1f, 0x15cda9` |

### 业务类型名称候选
| 名称 | 前三个命中偏移 |
|---|---|
| `BYDCarControlClient` | `0x11c1b5, 0x120bf0` |
| `BYDCheckInService` | `0x11c945, 0x120c40` |
| `BYDProtocolClient` | `0x11cef5, 0x121000` |
| `BYDVehicleInfo` | `0x121050` |

## App B
- Bundle：`com.devnull.kongche`；版本：1.3.0
- 可执行文件：`ipa-inspect/B/Payload/Kongche.app/Kongche`
- SHA-256：`702d66a327f49c4970faf77e8c9f4afa760ebdf6aec4ae5a195a64ab2769e838`

### 主机名字面量（不代表当前运行配置）
| 候选值 | 状态 |
|---|---|
| `dilinksuperappserver-cn.byd.auto` | 【待真机实测回填】DNS/TLS/请求调用关系未证实 |

### 接口路径字面量
| 路径 | 文件偏移 | 验证状态 |
|---|---|---|
| 本轮限定命名空间未发现 | — | 不代表没有通信 |

### 精确匹配业务字段
| 字段 | 文件偏移 |
|---|---|
| `appRegion` | `0x3269a8` |
| `autoLock` | `0x32535c` |
| `autoReconnect` | `0x3258f1, 0x41db91` |
| `autoRules` | `0x324810, 0x41cb10` |
| `autoTriggerBusy` | `0x324891, 0x41c991` |
| `autoTriggerQueue` | `0x324880, 0x41dba0` |
| `autoTriggerState` | `0x324860, 0x41dbc0` |
| `autoTriggers` | `0x32482a, 0x41d3aa` |
| `autoType` | `0x32506d, 0x326e99, 0x327078, 0x458ed0` |
| `autoUnlock` | `0x325351` |
| `beaconEnabled` | `0x325365` |
| `bleOnly` | `0x324451, 0x32e398` |
| `bleStatusTrustWindow` | `0x324b10, 0x41ddf0` |
| `blindSuppressedOutside` | `0x326200, 0x41de70` |
| `chargeGunConnectStatus` | `0x40adb0` |
| `chargeGunStatusRaw` | `0x327300` |
| `doorLocked` | `0x3271ee` |
| `emaRSSI` | `0x3257b7` |
| `enabled` | `0x3243fa, 0x326b5e, 0x32e366, 0x41d43e` |
| `glassBeaconMajor` | `0x414970` |
| `glassBeaconMinor` | `0x414990` |
| `lastBLELockAt` | `0x324af1, 0x41ede1` |
| `lastBLEStatusAt` | `0x324aff, 0x41d52f` |
| `lastDrivingProbeAt` | `0x324cf0, 0x41ef90` |
| `lastGattRSSI` | `0x325136, 0x41f086` |
| `lastLockFallbackMissAt` | `0x3249f0, 0x41f0d0` |
| `lastLockSentAt` | `0x3251ad, 0x41f10d` |
| `lastRSSI` | `0x325103, 0x325874, 0x41f190` |
| `lastReviewSaidLocked` | `0x324a30, 0x41f250` |
| `lastUnlockRefusalAt` | `0x325220, 0x41f330` |
| `lastUnlockRefusalWhy` | `0x325200, 0x41f350` |
| `lastUnlockSentAt` | `0x3251c0, 0x41f370` |
| `leftFrontDoorLock` | `0x40abf0` |
| `leftRearDoorLock` | `0x40ac30` |
| `localLockTruth` | `0x324ac9, 0x41f469` |
| `localLockTruthAt` | `0x324ae0, 0x41f480` |
| `lockArmed` | `0x3251a3, 0x41f873` |
| `lockCooldown` | `0x32541a` |
| `lockFallbackMissCount` | `0x3249d0, 0x41f880` |
| `major` | `0x325787, 0x3267fb, 0x32697c, 0x327c52, 0x41f90f` |
| `medianRSSI` | `0x3257ff` |
| `minor` | `0x32578d, 0x326801, 0x326982, 0x327c59, 0x41f95c` |
| `namePrefixes` | `0x3258e4, 0x41f9d4` |
| `onCarCondition` | `0x326317, 0x41fa97` |
| `proxArriveMeters` | `0x337a50` |
| `proxAutoFollowUpV1` | `0x32e350` |
| `proxAutoTriggersV1` | `0x32e330` |
| `proxLinkLossDelay` | `0x337a10` |
| `proxLockOnLinkLoss` | `0x337af0` |
| `proxNearBm` | `0x453128, 0x453448` |
| `proxRequireDoorsClosed` | `0x337a90` |
| `proxRequireEngineOff` | `0x337ab0` |
| `proxRequireEngineOffUnlock` | `0x337ad0` |
| `proxThresholdFarBm` | `0x3379f0` |
| `proxThresholdScheme` | `0x3379d0` |
| `proxUseTrend` | `0x453190` |
| `proxVerifyAfterBLE` | `0x337b10` |
| `proxWalkAwayMeters` | `0x337a70` |
| `recentUnlockTimes` | `0x3251e0, 0x4201c0` |
| `regionExitProbeAt` | `0x324950, 0x420240` |
| `regionExitProbeWait` | `0x324970, 0x420260` |
| `regionGateClosed` | `0x3261e0, 0x420280` |
| `regionGateText` | `0x3261f1, 0x420291` |
| `rightFrontDoorLock` | `0x40ac10` |
| `rightRearDoorLock` | `0x40ac50` |
| `rssi1m` | `0x326815, 0x327c6c` |
| `rssiPollInterval` | `0x325890, 0x420500` |
| `rulesVersion` | `0x3243bf` |
| `sawLeaveSinceLock` | `0x325280, 0x420580` |
| `statusAge` | `0x3244d3` |
| `statusText` | `0x324545, 0x420b55` |
| `thresholdBm` | `0x325373` |
| `trendSlope` | `0x32531e, 0x420dde` |
| `trendValid` | `0x325329, 0x420de9` |
| `trunkLocked` | `0x327228` |
| `unlockArmed` | `0x325197, 0x420e07` |
| `unlockCooldown` | `0x32540b` |
| `unlockSuppressedUntil` | `0x325260, 0x420e20` |
| `unlockedAt` | `0x3252ec, 0x420e3c` |
| `uuid` | `0x326847, 0x326977, 0x3270f5` |
| `vehicleBrand` | `0x326cbe, 0x3270b0, 0x32743e, 0x420fbe, 0x458f78` |
| `visitUnlocked` | `0x325189, 0x420fd9` |

### 业务类型名称候选
| 名称 | 前三个命中偏移 |
|---|---|
| `CarController` | `0x2bec28, 0x41c3ae, 0x572521` |
| `ProximityEngine` | `0x2c03e8, 0x41c46e, 0x57e2fd` |
| `RSSIFilter` | `0x2c04a0, 0x5ae409, 0x5aede7` |
| `ProximitySettings` | `0x2c04b0, 0x586f97, 0x594268` |
| `RSSIScope` | `0x2c07b8, 0x2ca1c8, 0x41c48d` |
| `RSSIMark` | `0x2c07c2, 0x57ec1c, 0x585b7e` |
| `RSSISample` | `0x2c0800, 0x57e324, 0x57e4c9` |
| `BeaconRanger` | `0x2c0ce8, 0x41c53e, 0x572b39` |
| `BydBleCentral` | `0x2c1610, 0x41c58e, 0x57ecd7` |
| `BydBleSession` | `0x2c1838, 0x41c5ee, 0x57c0e8` |
| `IBeaconConfigurator` | `0x2c1d40, 0x41c60e, 0x574aa4` |
| `IBeaconSniffer` | `0x2c2508, 0x41c64e, 0x57c1a2` |
| `IBeaconWake` | `0x2c28e8, 0x41c66e, 0x583e50` |
| `AutoRuleSet` | `0x2bd52f, 0x572da1, 0x57e2ac` |
| `AutoCondition` | `0x2bd4d0, 0x572d35, 0x57e927` |
| `AutoTrigger` | `0x2bd490, 0x2bd510, 0x2bd960` |
| `AutoTriggerSet` | `0x2bd510, 0x572ee3, 0x57e8d5` |
| `AutoFollowUpSet` | `0x2bd51f, 0x572e0b, 0x57e882` |
| `RuleContext` | `0x2bd908, 0x58550a, 0x585549` |
| `RuleCheck` | `0x2bd930, 0x57ea71, 0x585760` |
| `RuleFieldMeta` | `0x2bd952, 0x579488, 0x57e810` |
| `RuleField` | `0x2bd952, 0x2bd98a, 0x2bea18` |
| `RuleKind` | `0x2be627, 0x57ea93, 0x581a5f` |
| `RuleDirection` | `0x2be898, 0x57eaad, 0x580848` |
| `RuleFieldGroup` | `0x2bea18, 0x580881, 0x58269e` |
| `RuleOp` | `0x2bd983, 0x57ea0b, 0x580766` |
| `AutoTriggerChannel` | `0x2bd960, 0x57e9c7, 0x5807d3` |
| `AutoTriggerMode` | `0x2bd973, 0x57e9eb, 0x580798` |
| `VehicleStatus` | `0x2c3418, 0x57e3bd, 0x57e562` |
| `KeyStatus` | `0x2c0210, 0x5a841a, 0x5a8442` |
| `CarStatusService` | `0x2c2f80, 0x41c6ee, 0x574b45` |
| `CarControlService` | `0x2c2f30, 0x41c6ce, 0x5cd3d8` |
| `LogStore` | `0x2c0268, 0x41c44d, 0x5a8fd3` |
| `LockNotifier` | `0x5a85a8, 0x5a85cf, 0x5a8615` |
| `ActionSound` | `0x2bd0a8, 0x32dbb1, 0x32dbd1` |

## 下一步回填矩阵
| 链路 | 已有证据 | 待补资料 |
|---|---|---|
| 登录/刷新 | 路径或模型名线索；本轮不恢复鉴权实现 | 脱敏的正常登录/刷新接口合同、有效期、失败码；使用既有 SDK/服务接口 |
| 车辆状态 | 状态请求/结果路径名、锁/充电字段名 | 方法、关联请求 ID、异步结果轮询/超时及响应样例 |
| 能耗 | 能耗查询路径线索 | 日期/时区、单位、车辆标识字段与分页 |
| 车辆控制 | 提交/结果路径名称 | 正常 API 请求合同、受理与确认区别、幂等和失败恢复；本轮未实现重放 |
| BLE | Central/Session 类型名与 RSSI 状态字段 | 已文档化的服务/特征 UUID、属性、连接生命周期；不推定协议内容 |
| Beacon | Ranger/Wake/Configurator 类型候选 | UUID/major/minor、权限条件、真实 enter/exit 与初始快照时序 |
| 自动化 | armed/cooldown/trend/status 等字段候选 | 阈值、比较方向、稳定样本数、状态有效期、拒绝条件及优先级 |

## 对新工程的处理
该清单仅放入 Docs，未接入运行配置。路径名称没有自动赋给 CloudAPIConfiguration；BLE UUID、规则阈值、生产车控执行器仍未配置。
默认 dry-run 与现有权限门控保持。不能仅凭 `unlockCooldown` 等名字生成常数、条件顺序或实际车控请求。
GitHub Actions workflow 保持原样。本报告不代表已完成远程构建、签名或真机验收。
