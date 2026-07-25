import SwiftUI

// MARK: - Actor 线程安全演示页面
struct ActorDemoView: View {
    @StateObject private var viewModel = ActorDemoViewModel()
    
    var body: some View {
        NavigationStack {
            Form {
                // MARK: - 1. Actor 线程安全演示
                Section(header: Text("🎭 Actor 线程安全")) {
                    Text("场景：多个任务同时访问共享数据，Actor 自动保证线程安全")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button("▶️ 启动 10 个并发任务") {
                        viewModel.runConcurrentTasks()
                    }
                    .buttonStyle(.bordered)
                    
                    Text("计数器值: \(viewModel.counter)")
                        .font(.title)
                        .foregroundColor(.blue)
                    
                    Text("操作次数: \(viewModel.operationCount)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                // MARK: - 2. 数据竞争对比（不用 Actor）
                Section(header: Text("⚠️ 数据竞争（不用 Actor）")) {
                    Text("场景：直接访问共享变量会导致数据竞争")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button("▶️ 启动竞争任务") {
                        viewModel.runRaceConditionTasks()
                    }
                    .buttonStyle(.bordered)
                    .foregroundColor(.red)
                    
                    Text("不安全计数器: \(viewModel.unsafeCounter)")
                        .font(.title)
                        .foregroundColor(.red)
                }
                
                // MARK: - 3. Sendable 协议演示
                Section(header: Text("📤 Sendable 协议")) {
                    Text("场景：跨线程传递数据必须遵循 Sendable")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button("▶️ 测试 Sendable") {
                        viewModel.testSendable()
                    }
                    .buttonStyle(.bordered)
                    
                    Text(viewModel.sendableResult)
                        .font(.subheadline)
                        .foregroundColor(.green)
                }
                
                // MARK: - 4. 解释说明
                Section(header: Text("📖 关键概念")) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Actor: 自动保证线程安全的并发原语")
                        Text("• Sendable: 标记类型可以安全跨线程传递")
                        Text("• 数据竞争: 多个线程同时读写共享数据")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                
                // MARK: - 5. 重置
                Section {
                    Button("🔄 重置") {
                        viewModel.reset()
                    }
                    .buttonStyle(.bordered)
                }
            }
            .navigationTitle("Actor 线程安全")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - ViewModel
class ActorDemoViewModel: ObservableObject {
    @Published var counter = 0
    @Published var operationCount = 0
    @Published var unsafeCounter = 0
    @Published var sendableResult = ""
    
    // ✅ 使用 Actor 保证线程安全
    private let safeCounter = SafeCounter()
    
    // MARK: - 1. Actor 线程安全演示
    func runConcurrentTasks() {
        counter = 0
        operationCount = 0
        
        // 启动 10 个并发任务
        for _ in 1...10 {
            Task {
                for _ in 1...100 {
                    // ✅ 通过 Actor 访问，线程安全
                    await safeCounter.increment()
                    Task { @MainActor in
                        self.counter = await self.safeCounter.value
                        self.operationCount += 1
                    }
                }
            }
        }
    }
    
    // MARK: - 2. 数据竞争演示（不用 Actor）
    func runRaceConditionTasks() {
        unsafeCounter = 0
        
        // 启动 10 个并发任务，直接访问共享变量
        for _ in 1...10 {
            Task {
                for _ in 1...100 {
                    // ❌ 直接访问，可能导致数据竞争
                    unsafeCounter += 1
                    
                    // 模拟一些计算
                    try? await Task.sleep(nanoseconds: 1_000_000)
                }
            }
        }
    }
    
    // MARK: - 3. Sendable 协议演示
    func testSendable() {
        // ✅ User 结构体遵循 Sendable
        let user = User(id: 1, name: "Alice")
        
        Task.detached {
            // ✅ 可以安全跨线程传递
            let processed = await self.processUser(user: user)
            Task { @MainActor in
                self.sendableResult = "Sendable 测试成功: \(processed)"
            }
        }
    }
    
    private func processUser(user: User) async -> String {
        try? await Task.sleep(nanoseconds: 500_000_000)
        return "处理用户: \(user.name)"
    }
    
    // MARK: - 重置
    func reset() {
        counter = 0
        operationCount = 0
        unsafeCounter = 0
        sendableResult = ""
    }
}

// MARK: - Actor 定义（自动线程安全）
actor SafeCounter {
    fileprivate var value = 0
    
    func increment() {
        value += 1  // ✅ 自动线程安全
    }
    
    func decrement() {
        value -= 1  // ✅ 自动线程安全
    }
    
    var currentValue: Int {
        return value  // ✅ 自动线程安全
    }
}

// MARK: - Sendable 协议示例
// ✅ 结构体默认遵循 Sendable（如果所有成员都是 Sendable）
struct User: Sendable {
    let id: Int
    let name: String
}

// MARK: - 预览
struct ActorDemoView_Previews: PreviewProvider {
    static var previews: some View {
        ActorDemoView()
            .previewDevice("iPhone 15")
    }
}
