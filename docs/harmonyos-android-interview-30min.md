# 鸿蒙开发工程师面试题（约 30 分钟）

面向候选人：**鸿蒙约 1 年 + Android 经验较深**。  
目标：半小时内判断对方是否真写过 ArkTS/Stage 应用，以及 Android 功底能否迁移到鸿蒙，而不是背概念。

---

## 怎么用这套题

| 项 | 建议 |
|---|---|
| 时长 | 28–32 分钟，超时优先砍加分题，不砍场景题 |
| 形式 | 口头为主，场景题可对着白板/共享屏幕讲设计 |
| 难度 | 鸿蒙按「独立完成过一个模块」来挖，Android 按「能带问题」来挖 |
| 通过线 | 鸿蒙基础扎实 + 能讲清至少一个真实项目；Android 用来加分，不是否决项 |
| 否决 | 没写过 ArkTS；只做过旧 Java 兼容层；分不清 Ability 和页面；状态刷新完全讲不清 |

面试官按时间往下走。候选人某题卡住，用括号里的追问降难度，不要卡死。

---

## 时间表

| 时段 | 模块 | 目的 |
|---|---|---|
| 0–4 分钟 | 项目与背景 | 确认鸿蒙是真项目还是 Demo |
| 4–14 分钟 | 鸿蒙核心（3 题） | Ability、状态、列表/线程 |
| 14–22 分钟 | Android 迁移对比（2 题） | 看迁移能力和架构习惯 |
| 22–28 分钟 | 场景题（必问） | 区分「会用」和「能扛需求」 |
| 28–30 分钟 | 反问与收尾 | 动机、预期、缺口 |

---

## 一、开场：项目与背景（4 分钟）

### 1. 最近一个鸿蒙项目

请介绍最近一个鸿蒙项目：业务、你负责的模块、API 版本、用的是 Stage 还是 FA、ArkTS 还是 Java、有没有上架。

**追问**

- 纯血鸿蒙（HarmonyOS NEXT）还是带 AOSP 兼容的版本？
- 独立 Completely 做完的功能有哪些？有没有联调、上架、适配折叠屏/平板？
- DevEco 里 module 怎么拆的？有没有 HAR / HSP？

**听什么**

| 信号 | 含义 |
|---|---|
| 能说清 API 11/12/13+、Stage、ArkTS、`module.json5`、HAP | 真做过 |
| 只说「用 Java 在鸿蒙上跑 Android」 | 经验作废，后面题会穿帮 |
| 说不清自己写了哪些页面/接口 | 参与度低 |
| 能讲上架、签名、权限、多设备适配 | 比 1 年平均值强 |

**过渡话术：**「后面题目会拿你这个项目举例，不确定的直接说不确定。」

---

## 二、鸿蒙核心（10 分钟，三选三，超时砍第 3 题）

### 2. 启动链路与生命周期（必问）

从用户点图标到看到首页，Stage 模型里这些对象各是什么、顺序是什么：

`AbilityStage` → `UIAbility` → `WindowStage` → `@Entry` 页面

再对比：一个 `UIAbility` 里多个页面，和 Android 里多个 `Activity` 有什么不同？

**追问**

- `onCreate`、`onWindowStageCreate`、`onForeground`、`onBackground`、`onDestroy` 各在什么时机？
- 页面的 `aboutToAppear` / `onPageShow` / `aboutToDisappear` 和 Ability 生命周期怎么对应？
- 进程被杀再回来，状态怎么恢复？

**参考答案（要点）**

1. **AbilityStage**：进程级，模块加载时创建，适合做进程内初始化。
2. **UIAbility**：应用组件，类似 Activity 的「界面能力」载体，但一个 UIAbility 通常对应一个窗口，页面在窗口内用路由切换。
3. **WindowStage**：窗口管理；`onWindowStageCreate` 里 `loadContent()` 加载首页。
4. **典型顺序：**  
   `AbilityStage.onCreate` → `UIAbility.onCreate` → `onWindowStageCreate`（loadContent）→ 页面 `aboutToAppear` → `UIAbility.onForeground` → 页面 `onPageShow`。
5. **和 Activity 的关键差异：**  
   Android 常见「一页一个 Activity」；鸿蒙更接近「一个 Ability + 多页面」。页面栈由 `router` 或（推荐）`Navigation` 管理，而不是一堆 Activity。

**评分**

- **3 分：** 顺序正确，能对比 Activity，知道页面 ≠ Ability。
- **2 分：** 能说 UIAbility 和页面，顺序有小错。
- **1 分：** 把 Ability 当成 Activity 的改名，说不清 WindowStage。
- **0 分：** FA/Stage 都分不清。

---

### 3. 状态管理（必问，最容易筛掉背题的人）

`@State`、`@Prop`、`@Link`、`@Provide` / `@Consume` 分别解决什么问题？

看这段代码，点击后父组件的数字会变吗？为什么？应该怎么改？

```ts
@Component
struct Child {
  @Prop count: number = 0

  build() {
    Button('+1').onClick(() => {
      this.count++
    })
  }
}

@Entry
@Component
struct Parent {
  @State count: number = 0

  build() {
    Column() {
      Text(`${this.count}`)
      Child({ count: this.count })
    }
  }
}
```

**追问**

- 如果传的是对象，子组件改了 `user.name`，父页面为什么有时不刷新？
- `@Observed` + `@ObjectLink`（或 V2 的 `@ObservedV2` / `@Trace`）解决什么？
- 跨很多层传值，除了 Provide/Consume，还可以用什么？（AppStorage、LocalStorage、事件）

**参考答案**

| 装饰器 | 方向 | 用途 |
|---|---|---|
| `@State` | 组件内部 | 本组件拥有的、变化要刷新 UI 的状态 |
| `@Prop` | 父 → 子，单向 | 子组件相当于拿到副本，改了不同步父 |
| `@Link` | 双向 | 子改父也改 |
| `@Provide` / `@Consume` | 跨层级 | 避免一层层往下传 |

上面代码：**父组件不会变。** `@Prop` 是单向的，子组件 `this.count++` 只改自己那份。  
改法：父传 `@Link`，或子通过回调 `onIncrement()` 让父去 `this.count++`。对象场景更推荐回调 / 状态提升，避免双向绑得太乱。

对象不刷新的常见原因：只改了对象内部字段，引用没变，且没有 `@Observed` / V2 的深度观察。

**评分**

- **3 分：** 四种装饰器清楚，能指出 `@Prop` 单向，能讲对象刷新。
- **2 分：** 知道 Prop/Link 方向，对象问题含糊。
- **1 分：** 只会说「响应式」，分不清方向。
- **0 分：** 没写过 ArkUI 状态。

---

### 4. 列表性能或并发（二选一，看项目）

候选人项目有长列表，问列表；否则问线程。

#### 4A. 列表

`ForEach` 和 `LazyForEach` 的区别？`key` 做什么？  
列表 1000 条、每条有图，你会怎么做？（分页、复用、图片、嵌套）

**参考答案**

- `ForEach`：当前数据全量创建子组件，短列表可以。
- `LazyForEach`：可见区域才创建，类似 RecyclerView 的回收，长列表必须用。
- `key`：diff 时识别「是不是同一项」，key 不稳会导致闪烁、状态错乱、滚动跳动。
- 优化：分页、图片缓存与尺寸、减少布局嵌套、`cachedCount`、避免在 `build()` 里做重计算、item 内部状态不要和错位的 item 绑死。

#### 4B. 并发

首页要请求接口并解析一个大 JSON，这段逻辑能写在 `aboutToAppear` 里直接算吗？  
`TaskPool` 和 `Worker` 怎么选？子线程算完怎么回到 UI？页面已经销毁了，请求才返回，怎么办？

**参考答案**

- UI 线程不能做重活，和 Android 主线程一个道理。
- **TaskPool：** 短时、可拆的任务，系统调度，不要长期占着。
- **Worker：** 需要长期存活的后台线程、独立上下文。
- 子线程不能直接改 `@State`，要把结果切回主线程再赋值。
- 页面销毁：在 `aboutToDisappear` 里取消请求 / 加 cancelled 标记，避免对已销毁组件 setState。

**评分**

- **3 分：** 能对应到 RecyclerView / Handler 经验，并说出鸿蒙具体 API。
- **2 分：** 方向对，API 名字含糊。
- **1 分：** 只知道「别卡 UI」。
- **0 分：** 准备在 UI 线程里硬算，且不觉得有问题。

---

## 三、Android → 鸿蒙迁移（8 分钟）

候选人 Android 深，这一段用来看「会不会把安卓习惯生搬过来」以及「迁移时有没有踩过坑」。

### 5. 概念映射（必问，控在 3 分钟）

请把下面概念映射到鸿蒙，并指出「最容易映射错」的两个：

Activity / Intent / Fragment / Service / Broadcast / SharedPreferences / RecyclerView / ViewModel / Handler / startActivityForResult

**参考映射（允许不完全一一对应）**

| Android | 鸿蒙（常见对应） | 容易错在哪 |
|---|---|---|
| Activity | UIAbility + 窗口内页面 | 把每个页面都做成 UIAbility |
| Intent | Want | Want 传参能力更弱，大对象不能塞进去 |
| Fragment | 自定义组件 / Navigation 目的页 | 没有 Fragment 那套回退栈语义 |
| Service | ExtensionAbility / 后台任务 / 前台服务通知 | 后台限制更严 |
| Broadcast | 公共事件 Common Event | 不要当全局总线滥用 |
| SharedPreferences | Preferences | API 异步习惯不同 |
| RecyclerView | LazyForEach + List/Grid | 没有 Adapter/ViewHolder 这套，但复用思想在 |
| ViewModel | 独立 ViewModel 类 + AppStorage/LocalStorage | 系统不自带 AndroidX ViewModel |
| Handler/Looper | TaskPool / 主线程回调 | 没有 Looper 消息队列那套手感 |
| startActivityForResult | Navigation 回调、EventHub、状态提升 | 没有系统级 Result API 那么直观 |

**好答案特征：** 说「不是改名，是模型不同」，能举自己踩过的坑（Want 传复杂对象、Ability 数量过多、用 router 导致生命周期乱）。

**差答案特征：** 逐条背对照表，问「为什么不能每个页面一个 UIAbility」答不上来。

---

### 6. 架构与工程质量（必问）

你们鸿蒙工程怎么分层？网络请求写在哪？页面销毁、快速重复点击、Token 过期怎么处理？

如果让你把一个 Android 模块迁过来（例如列表 + 详情 + 登录态），你先迁什么、最大风险是什么？

**追问（选 1–2 个）**

- 有没有封装 HAR？多个模块怎么复用 UI？
- 权限申请流程？拒绝后怎么走？
- 你怎么做暗色模式 / 折叠屏 / 横竖屏？
- 包体积、启动耗时有没有做过？

**听什么**

- **好：** UI / ViewModel / Repository 分开；请求可取消；登录态用全局存储而不是满天 Want；能说 Navigation 而不是处处 `router.pushUrl`。
- **中：** 能做功能，逻辑都写在组件里，但知道这不好。
- **差：** 所有请求写在 `aboutToAppear`，没有错误态，用静态变量当全局状态还觉得没问题。

Android 深的人，这里应能主动提到：生命周期泄漏、配置变更、主线程、列表复用错乱——即使鸿蒙 API 不熟，思路在就有培养价值。

---

## 四、场景题（6 分钟，必问，区分度最高）

### 7. 商品列表 + 详情 + 收藏

做一个商品列表页和详情页，要求：

1. 列表分页加载，下拉刷新。
2. 点击进入详情，只传商品 id，不传整个对象。
3. 详情页收藏/取消收藏，返回列表后对应 item 的收藏状态要变，不要整页刷新。
4. 弱网、接口失败、空列表、用户飞速连点，都要能处理。
5. 用户进了详情又马上返回，接口后到，不能把错误状态写到已经不存在的页面上。

请讲：页面结构、状态放哪、接口何时发、收藏怎么同步、哪些坑。

**不必写完整代码。** 能画页面图 + 说数据流即可。

**合格设计（不必一字不差）**

```
ListPage                         DetailPage
  LazyForEach                      根据 id 拉详情
  page / loading / error           收藏按钮
  下拉刷新                          成功后回写列表数据源
           Navigation.push(id)
           返回时带收藏结果，或共享 store
```

- **传参：** Want/路由只传 id；详情自己请求，避免列表数据过期。
- **收藏同步（任选合理方案）：**
  - 详情返回时带 `{id, favored}`，列表里按 id 改那一项；
  - 共享的商品 store（AppStorage 或单例 ViewModel）；
  - 事件总线（项目已有再用，不要新造一轮）。
- **分页：** 加载中禁止重复请求；最后一页不再请求。
- **销毁：** `aboutToDisappear` 取消请求或忽略回调。
- **连点：** 按钮 loading / 节流。
- **列表更新：** 改对应 item 或替换该 index 的数据，不要 `list = []` 再全量赋值导致闪回顶部（除非你明确要刷新）。

**追问（有时间再加）**

- 收藏接口成功前，要不要先本地改 UI（乐观更新）？失败怎么回滚？
- 图片很多怎么避免滚动卡顿？
- 如果详情也能改标题，列表要不要同步？

**评分**

- **3 分：** 数据流清楚，能处理返回同步和销毁后回调，列表用懒加载。
- **2 分：** 功能能跑，同步用「回来重新请求整页」，能说出取舍。
- **1 分：** 只会 push 整个对象，返回不管，没有错误处理。
- **0 分：** 讲成多个 Activity + Intent 塞 Serializable。

---

## 五、加分题（有时间再问，1–2 个）

这些不是 1 年经验的必会项，答上来可以往「可独立负责模块」抬一档。

1. **模块形态：** HAP、HAR、HSP 分别做什么？动态共享包解决什么问题？
2. **一次开发多端：** 你实际做过哪些断点（`grid`、窗口宽度、折叠屏）？哪些布局不能只靠自适应？
3. **HarmonyOS NEXT：** 没有 AOSP 之后，WebView、推送、地图、支付这些你怎么接？踩过哪些坑？
4. **安全：** 权限在 `module.json5` 声明和运行时申请的关系；敏感权限被拒怎么降级。
5. **性能：** 用过 Profiler 吗？做过卡顿、内存、启动优化没有？

---

## 六、反问与收尾（2 分钟）

建议问候选人：

- 你期望这个岗位里，鸿蒙和 Android 各占多少时间？
- 你还想补哪块鸿蒙能力？（分布式、元服务、NDK、多设备）
- 有没有不能加班/不能做上架的约束？

候选人反问时，注意他问的是业务和技术成长，还是只问薪资——后者不否决，但要心里有数。

---

## 评分表（面试官当场勾）

总分 15 分。建议：**11 分以上录用；8–10 分看 Android 深度和培养意愿；7 分以下不建议。**

| 题 | 满分 | 得分 | 备注 |
|---|---|---|---|
| 1 项目真实性 | 3 |  |  |
| 2 生命周期 / Ability | 3 |  |  |
| 3 状态管理 | 3 |  |  |
| 4 列表或并发 | 2 |  | 可并入场景题印象 |
| 5–6 Android 迁移 + 架构 | 2 |  |  |
| 7 场景题 | 2 |  | 权重已体现在否决项 |

更实用的判定（比分数重要）：

| 结论 | 条件 |
|---|---|
| **可独立做鸿蒙业务页** | 题 2、3、7 都不低于「中」，项目是真的 |
| **可培养，先做迁移/Android 向鸿蒙** | 鸿蒙偏生，但 Android 生命周期、列表、线程、架构很清楚，题 7 思路对 |
| **不建议** | 没写过 ArkTS，或场景题完全按 Android 生搬，或项目经历经不起追问 |

**红灯（一票否决）**

- 鸿蒙经历只有「用 Java 跑旧鸿蒙兼容 Android」。
- 不知道 UIAbility 和页面的区别。
- 认为子组件改 `@Prop` 就能改父组件，经提醒仍不理解单向数据流。
- 场景题要把整个对象塞进路由，且返回后不做任何同步。

**绿灯（强烈建议过）**

- 能讲自己项目里的一次线上问题（卡顿、生命周期、状态不同步）。
- 主动对比 Navigation vs 多 Ability，能说出为什么。
- Android 侧能讲清楚 Handler、RecyclerView 复用、内存泄漏，并迁移到鸿蒙说法。

---

## 面试官速查（打印一页）

1. 项目：Stage？ArkTS？API 几？上架了吗？你写了哪块？  
2. 点图标到首页：AbilityStage / UIAbility / WindowStage / 页面，顺序？  
3. `@Prop` 那段代码，父组件变不变？对象为什么不刷新？  
4. LazyForEach 或 TaskPool，结合 Android 对比。  
5. Activity/Intent/RecyclerView/ViewModel 怎么对应，哪两个最容易错？  
6. 列表+详情+收藏：id 传递、返回同步、销毁后回调、分页连点。  
7. 候选人问题。

---

## 可选：会前 5 分钟笔试题（远程面试可先发）

不占面试时间。让候选人用文字回答，面试时只对答案里的漏洞追问。

1. `@Prop` 和 `@Link` 的区别，举一个必须用回调而不是 `@Link` 的例子。  
2. 为什么长列表要用 `LazyForEach`，`key` 重复会怎样？  
3. 把 Android 的 `ViewModel + LiveData + Retrofit` 迁到鸿蒙，你准备用什么替代，理由是什么。

---

## 岗位画像（给面试官对齐预期）

这不是鸿蒙专家岗，也不是初级 Android 岗。

- **必须有：** ArkTS + Stage + 真实页面开发（列表、路由、网络、状态）。
- **必须能迁移：** Android 的生命周期意识、主线程意识、列表意识、模块化意识。
- **一年经验不必有：** 分布式、元服务、OpenHarmony 底层、自研渲染、多设备框架设计。
- **Android 深的价值：** 排障、性能、架构、Code Review；鸿蒙 API 可以边做边补。
- **最危险的候选人：** Android 很熟，把每个页面做成 UIAbility，用静态变量传对象，觉得「差不多换套 API」。
