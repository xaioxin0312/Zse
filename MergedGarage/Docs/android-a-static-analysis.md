# Android A 包静态分析（APK）

- 文件 SHA-256：`ca3bd2c821a3c357cadf02383e21fee1f606b870f84fce65673ee244eabfedf4`
- 文件大小：13238520 bytes
- DEX：classes.dex, classes2.dex
- Manifest：Android binary XML，15292 bytes

本次从 DEX string_ids 表提取字面量，记录 DEX 文件和 string index；这能提供代码关联候选，但并不证明调用路径或在线可用性。未解密 payload、未提取认证密钥、未执行请求。
本 APK 与 iOS A 主程序的静态 path literal 有 **14 条路径交集**，DEX string index 见 `StaticRouteCandidates.json`。APK 额外出现 `/app/auth/login` 字面量，且有 `Authorization`、`access token` 命名线索。它们提供了有价值的定位点，但仍没有把 method、登录 body、响应 token 字段、刷新流程、签名或实际调用顺序连成证据链。

| DEX | String index | 字面量 |
|---|---:|---|
| classes2.dex | 45152 | `https://dilinksuperappserver-cn.byd.auto` |

## 路径候选
| DEX | String index | 路径 |
|---|---:|---|
| classes2.dex | 9615 | `/app/auth/getAllListByUserId` |
| classes2.dex | 9616 | `/app/auth/login` |
| classes2.dex | 9617 | `/club/sea/cRights/integral/user/user` |
| classes2.dex | 9618 | `/club/sea/commonUc/activity/sign/signIn` |
| classes2.dex | 9619 | `/control/rc/getStatusNow` |
| classes2.dex | 9620 | `/control/rc/remoteAwakeRequest` |
| classes2.dex | 9621 | `/control/rc/remoteControl` |
| classes2.dex | 9622 | `/control/rc/remoteControlResult` |
| classes2.dex | 9623 | `/control/smartCharge/homePage` |
| classes2.dex | 9624 | `/control/vehicleCommon/remotePowerOff` |
| classes2.dex | 9630 | `/vehicle/vehicleswitch/verifyControlPassword` |
| classes2.dex | 9631 | `/vehicleInfo/gps/locationRequestService` |
| classes2.dex | 9632 | `/vehicleInfo/vehicle/getEnergyConsumption` |
| classes2.dex | 9633 | `/vehicleInfo/vehicle/vehicleRealTimeRequest` |
| classes2.dex | 9634 | `/vehicleInfo/vehicle/vehicleRealTimeResult` |

## 登录/鉴权/网络相关字面量
| DEX | String index | 字面量 |
|---|---:|---|
| classes.dex | 37897 | `Login` |
| classes.dex | 61284 | `Token` |
| classes.dex | 89202 | `token` |
| classes2.dex | 9616 | `/app/auth/login` |
| classes2.dex | 10798 | `Authorization` |
| classes2.dex | 29075 | `TOKEN` |
| classes2.dex | 34929 | `authorization` |
| classes2.dex | 39214 | `expiresAt` |
| classes2.dex | 47924 | `login` |
| classes2.dex | 57205 | `token` |
| classes.dex | 12793 | `Delete` |
| classes.dex | 74812 | `delete` |
| classes.dex | 76134 | `get` |
| classes.dex | 86057 | `post` |
| classes.dex | 86282 | `put` |
| classes2.dex | 12034 | `Content-Type` |
| classes2.dex | 12327 | `DELETE` |
| classes2.dex | 12561 | `Delete` |
| classes2.dex | 13879 | `GET` |
| classes2.dex | 25699 | `POST` |
| classes2.dex | 25777 | `PUT` |
| classes2.dex | 34681 | `application/json` |
| classes2.dex | 37058 | `content-type` |
| classes2.dex | 38122 | `delete` |
| classes2.dex | 40105 | `get` |
| classes2.dex | 45152 | `https://dilinksuperappserver-cn.byd.auto` |
| classes2.dex | 51808 | `post` |
| classes2.dex | 52123 | `put` |

## 车辆业务字符串（截取）
| DEX | String index | 字面量 |
|---|---:|---|
| classes2.dex | 34969 | `available_integral_sum` |
| classes2.dex | 35851 | `chargeGunConnectStatus` |
| classes2.dex | 47681 | `leftFrontDoorLock` |
| classes2.dex | 47690 | `leftRearDoorLock` |
| classes2.dex | 53410 | `rightFrontDoorLock` |
| classes2.dex | 53419 | `rightRearDoorLock` |
| classes2.dex | 58103 | `vehicleBrand` |
| classes2.dex | 58105 | `vehicleImageURL` |
| classes2.dex | 58106 | `vehicleModel` |
| classes2.dex | 58107 | `vehicleModelName` |
| classes2.dex | 58109 | `vehiclePlate` |

## 当前局限

- `.apk.1` 实际为 ZIP/APK 容器，包含 `classes.dex`、`classes2.dex` 和二进制 AndroidManifest。
- 本环境未发现 JADX/apktool/aapt 工具，所以本轮做到 DEX string table 与业务字面量提取，未生成 Java/Kotlin 伪源码，也未完整解析 Manifest 的权限/component 属性。
- 下一步如需更完整静态关联，可在 macOS/Linux/Windows 安装 JADX 后对同版本 APK 做只读反编译，查看 Retrofit 接口/DTO/调用点，并将结果与 iOS 路径候选逐条比对。
- 任何主机、path、字段或 auth 名称均先当候选；base URL、鉴权头、token 刷新、签名算法、请求参数与响应模型待正式文档/脱敏样例核对。
- 不把这些字符串自动写进运行时网络配置，不建立真实会话或调用车辆控制接口。
