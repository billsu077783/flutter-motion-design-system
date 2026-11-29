# FMDS 组件关系与协同操作契约 v1.0

> 状态：审查后建议基线，待确认；2026-11-29。适用于 M1–M5。本文为规范设计，不代表现有代码已实现。MUST 表示强制，SHOULD 表示默认建议，MAY 表示可选扩展。

## 1. 审查结论与依据

原提案的核心方向成立：组件可独立选择材质引擎，存在连续材质变换关系的组件必须同引擎。但原八类关系、四种策略、十七种操作混合了结构、身份、渲染、事件与调度，若全部固化为公共枚举会造成组合爆炸。建议保留最小正交模型，不追求穷举所有未来效果。

对照成熟框架的设计惯例（以下为已知公开设计模式的比较，未实时查阅版本文档）：Flutter Widget/Element/Key 区分配置与身份，InheritedWidget 负责继承，Overlay/CompositedTransformTarget/CompositedTransformFollower负责浮层定位，Hero 负责共享元素；AnimationController/Ticker 管理时间；Focus/Semantics/GestureArena 管理交互。SwiftUI matchedGeometryEffect 将视觉匹配与普通布局分离；Jetpack Compose SharedTransitionScope 区分共享元素和共享边界；Material Motion 将容器变换、共享轴、淡入淡出等作为转场模式，而非组件关系类型。这些模式支持 FMDS 将身份、布局、动画与材质职责分离，但不直接规定 FMDS 的同引擎规则。

参考入口（供实现阶段复核）：https://api.flutter.dev/flutter/widgets/Hero-class.html 、https://api.flutter.dev/flutter/widgets/InheritedWidget-class.html 、https://api.flutter.dev/flutter/widgets/CompositedTransformFollower-class.html 、https://api.flutter.dev/flutter/animation/AnimationController-class.html 、https://developer.apple.com/documentation/swiftui/view/matchedgeometryeffect(id:in:properties:anchor:issource:) 、https://developer.android.com/develop/ui/compose/animation/shared-elements 、https://m3.material.io/styles/motion/overview 。

## 2. 原提案逐项审查

| 原设计 | 决策 | 理由 |
|---|---|---|
| Morph / Shared Element / Transfer | 合并底层连续实体操作协议，保留不同语义入口 | 都涉及视觉身份映射，但状态交接不同 |
| Composition / Containment | 交给组件树；仅共享材质表面时注册约束 | 普通父子关系不需要图注册 |
| Attachment | 复用锚点与 Overlay；连续连接才进入材质操作 | 定位与材质连接正交 |
| Coordination | 复用事件、状态及动画时钟 | 不应重造状态管理 |
| Navigation | 场景适配器 | 路由不是组件关系边 |
| Independent / Inherited | 移出关系策略，归入引擎解析 | 一个是无约束，一个是默认选择 |
| Unified | 保留为强一致性约束 | 体现用户明确要求 |
| Delegated | 改为操作执行者选择 | 不应暗示可以跨引擎渲染连续材质 |
| Sequence / Parallel | 移至调度器 | 可组合任何操作 |
| Merge / Split / Connect | 保留可选能力 | 多实体拓扑不同于一对一变换 |

## 3. 最小模型与职责边界

五个正交维度：组件身份（稳定 ID、生命周期代次）、引擎选择（显式/作用域/应用默认）、关系约束（无强约束/同引擎）、操作描述（参与者角色、实体映射、目标几何）、调度（时间、冲突、中断）。关系运行时只管理显式声明的协同操作和强约束，不镜像整个 Widget 树。

Component Runtime 拥有组件交互状态与 Renderer；Engine Runtime 拥有引擎注册、初始化及切换事务；Relationship Runtime 拥有关系注册、域解析、操作锁、状态机与交接；Scene Adapter 连接 Navigator、Overlay、锚点及坐标系；Engine Operation Renderer 拥有材质几何、光学、物理及绘制。Flutter 继续负责布局、文本、IME、焦点、语义、手势竞争、滚动与路由。不得引入第二套 Widget 树或全局业务状态容器。

## 4. 强一致性域（规范）

R01：无连续材质关系的组件 MAY 独立选择引擎。R02：声明 Morph 关系的端点 MUST 始终属于同一引擎域，即使尚未执行动画；共享元素、材质融合、分裂、桥接、共享移动表面同理。普通内容槽、独立图标、独立浮层、纯布局不自动加入域。

R03：同引擎指同一个注册引擎实例及兼容运行上下文，不仅是 manifest.id 相等；同一引擎允许不同组件参数。域内可有不同尺寸、圆角和光学参数。不同渲染后端只有在引擎明确支持连续交接时才允许协同，否则拒绝操作。

R04：强关系构成无向超边（支持多对多），连通分量形成域。方向属于操作，不属于一致性边。弱关系不传递。环合法；重复关系按稳定关系 ID 管理；删除边后重新计算受影响连通分量，不能只用不可拆分的 union-find。未挂载端点以声明身份保留约束，不持有失效 Renderer。域范围限定于明确的运行上下文，避免全局 ID 冲突。

R05：解析顺序：域显式引擎 > 域成员一致的显式指定 > 域声明所在作用域 > 应用默认。多个显式指定冲突 MUST 拒绝；没有域级作用域且成员继承不同默认值时 MUST 报歧义，要求显式域配置，不以注册顺序决定。独立组件保持 explicit > nearest scope > app default。继承值不是强制覆盖；域成员实际引擎必须统一。

R06：动态注册关系时若已有不同引擎，不得先发布非法域；先校验并事务化统一，或拒绝注册。域合并、拆分及端点卸载须在安全边界生效。拆分后保留当前引擎，直到下一次显式解析或切换，避免意外闪变。

## 5. 操作模型与覆盖矩阵

| 操作族 | 示例 | 强约束 | 实现边界 |
|---|---|---|---|
| Continuity / Transform | Button→Input、Card→Dialog、连续展开收缩 | 是 | 1:1 视觉实体映射 |
| Relocate | Hero、选中背景迁移、跨容器拖动同一材质 | 是（连续实体） | 身份与坐标迁移 |
| Topology | Merge、Split、Connect、Disconnect | 是 | 多对多映射；Connect 不消灭身份 |
| Presence | Enter、Exit、独立替换、淡入淡出 | 否 | 各自引擎绘制 |
| Geometry | Translate、Resize、Reorder、普通 Drag/Drop | 否 | 优先 Flutter 布局/手势；连续实体跨端点则 Relocate |
| Anchor | Tooltip、Popover、Dropdown | 否 | 锚点、碰撞、裁剪；连续材质才 Transform/Topology |
| Scene | Push/Pop、Modal、交互返回 | 否（默认） | 路由适配器组合上述操作 |
| Coordination | 同步、顺序、并行、错峰、滚动驱动 | 否 | 调度器/共享进度，不是实体操作 |

补充场景：列表虚拟化与复用、异步目标出现、跨 Overlay/Route、响应式重排、RTL、键盘弹出、窗口变化、嵌套滚动、手势中断、应用暂停、低性能降级、无障碍减弱动画、焦点与文本编辑、多个窗口/渲染视图。跨 FlutterView 的连续材质操作默认不支持，除非后端明确提供共享坐标和资源协议。该模型覆盖常见场景类别，不承诺所有未来动画都已实现。

## 6. 接口草案（非现有 API）

```dart
enum FMContinuity { independent, material }
enum FMOperationKind { transform, relocate, merge, split, connect, disconnect,
  enter, exit, geometry }
// Anchor / Navigation are adapters; sequence / parallel are scheduling.
// Descriptor: id, sources, targets, continuity, entityMapping,
// geometry, interactionPolicy, fallbackPolicy, operationParameters.
// Capability: supports(descriptor, backendContext) -> supported / reason.
// Runtime: registerRelation, unregisterRelation, execute, cancel,
// requestDomainEngineSwitch.
```

操作描述 MUST 校验参与者数量、角色、重复身份、方向及连续性；Morph 不允许声明 independent 来绕过约束。引擎能力按操作、组件组合、方向、后端、质量等级查询，而非简单布尔矩阵。使用可选能力接口，避免迫使所有引擎实现空方法；稳定前不冻结具体类名。自定义操作通过带命名空间的描述扩展，不增加核心枚举的无穷分支。

## 7. 操作生命周期与冲突

状态机：requested → validating → preparing → running → committing → completed；失败或取消进入 rollingBack → failed/cancelled；所有终态执行一次 cleanup。准备阶段捕获身份代次、布局坐标、状态、材质参数及资源租约，提交前复核代次。异步等待必须可失效；不允许已卸载组件被回调复活。

操作锁针对参与者及资源：互斥的材质操作不得同时控制同一实体；独立属性可并行，前提是声明写入通道且无冲突。默认拒绝冲突，显式策略可排队、替换或合并目标；不默认抢占。Reverse/Retarget/交互进度为可选能力，不能支持时明确拒绝或安全取消。动画进度与逻辑提交分离，弹簧可超调但提交状态不可重复。Reduced motion 保持相同语义与约束，可跳过中间帧。

交互所有权：每个实体任一时刻仅一个有效 hit-test、焦点及语义所有者；临时 Overlay 不重复暴露语义。文本控制器、选区、IME 与业务状态由宿主明确交接，不因视觉 Morph 自动复制；取消恢复原所有者。路由返回、手势取消、目标卸载、布局改变均须有明确终态。清理失败记录诊断，不得把已经提交的操作伪报为未提交。

## 8. 引擎切换事务（强制）

独立组件可单独切换；域内任何切换请求 MUST 经域协调器。现有 FMComponentRuntime.replaceEngine / switchEngine / FMEngineBinding 不能绕过约束。域切换流程：锁定域版本 → 校验全部端点及能力 → 初始化目标共享引擎 → 为全部已挂载成员准备 Renderer（未挂载成员记录目标）→ 帧边界复核最新状态与域版本 → 无 await 的原子发布 → 批量通知 → 释放旧 Renderer。准备失败释放新资源，旧域完全不变；发布阶段不得执行可失败的用户回调；清理异常单独报告。引擎由注册表/宿主管理，不由单组件销毁；初始化应幂等并合并并发请求。

操作执行期间域切换默认排队，或经明确取消策略后执行。最新请求优先仅适用于尚未提交的同域请求；不能撤销已提交事务。状态保留包括逻辑状态与公共参数，不保证不同材质的内部弹簧速度可迁移；跨材质动画连续性为独立可选能力。禁止跨引擎 Morph，即使引擎声称支持；普通跨引擎淡入淡出是独立 Presence 操作，不能静默替代 Morph。

## 9. 性能、降级与诊断

只注册显式关系；按受影响域增量更新，避免每帧遍历全图。共享时钟、资源租约及引用计数；纹理不得由多个所有者重复释放。引擎内降级可改变质量但不得改变身份、约束或操作语义；不支持时返回结构化原因，宿主可显式选择独立替代动画。诊断至少包含 relationId、operationId、domainId、引擎、端点、失败阶段与原因。调试可视化只在 Gallery，不进入正式 Package。

## 10. 实施计划与验收

| 阶段 | 必须交付 | 验收 |
|---|---|---|
| M1 | 契约、最小域模型、切换入口约束；不实现完整动画 | 冲突拒绝、传递性、域拆分、原子切换/回滚 |
| M2 | Glass 几何、坐标与资源能力 | 基准像素、不同尺寸、资源生命周期 |
| M3 | 操作状态机、Transform/Relocate、Anchor/Scene 适配、调度 | 中断、反向、焦点语义、路由、交互进度 |
| M4 | Liquid 拓扑能力 | Merge/Split/Connect、多实体资源与取消 |
| M5 | Metal/Light 能力适配 | 同一契约，不支持能力明确拒绝 |

验收用例（最低集合）：T01 独立不同引擎合法；T02 Button→Input 不同引擎拒绝；T03 A-B-C 强约束传递，弱边不传递；T04 删除桥边拆域；T05 显式冲突与继承歧义；T06 域合并失败不发布；T07 单组件 API 无法绕过域；T08 N 个 Renderer 中任一准备失败全回滚；T09 切换期间状态更新与销毁；T10 并发切换与操作锁；T11 共享元素跨路由及坐标变化；T12 Overlay 不重复交互/语义；T13 Reduced motion 与取消保持语义；T14 不支持的能力明确报错；T15 纹理租约与清理异常；T16 列表复用/目标缺失；T17 多端点拓扑映射；T18 普通布局与状态联动不注册强域；T19 不同后端及跨视图拒绝；T20 Golden 与真实设备性能验证。每项应关联自动化测试或明确人工验收记录，不能以构建成功代替功能验收。

## 11. 非目标与待确认决策

不重造 Flutter 状态管理、布局、路由、手势系统；不强制普通容器子组件同引擎；不要求所有引擎支持所有操作；不承诺跨引擎材质 Morph；不提前实现通用图编辑器、动画 DSL 或分布式事务。M1 只落实必要约束和事务入口，完整操作调度在 M3。本文新增的域显式优先级、歧义拒绝、拆域保留当前引擎、默认冲突拒绝均为审查建议，待用户确认后成为正式基线。当前仓库未修改，未对实际实现逐行审计，未运行测试。