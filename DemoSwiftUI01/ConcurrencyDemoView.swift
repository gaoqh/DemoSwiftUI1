import SwiftUI

// MARK: - 结构化并发演示页面
struct ConcurrencyDemoView: View {
    @StateObject private var viewModel = ConcurrencyDemoViewModel()
    
    var body: some View {
        NavigationStack {
            Form {
                // MARK: - 1. Task 基础用法
                Section(header: Text("📋 Task 基础用法")) {
                    Text("场景：创建一个异步任务，等待其完成")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button("▶️ 执行 Task") {
                        viewModel.runBasicTask()
                    }
                    .buttonStyle(.bordered)
                    
                    Text(viewModel.taskResult)
                        .font(.subheadline)
                        .foregroundColor(.blue)
                }
                
                // MARK: - 2. async let 并发执行
                Section(header: Text("⚡ async let 并发执行")) {
                    Text("场景：同时启动多个异步任务，最后汇总结果")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button("▶️ 执行 async let") {
                        viewModel.runAsyncLet()
                    }
                    .buttonStyle(.bordered)
                    
                    ForEach(viewModel.asyncLetResults, id: \.self) { result in
                        Text(result)
                            .font(.subheadline)
                            .foregroundColor(.green)
                    }
                }
                
                // MARK: - 3. TaskGroup 动态并发
                Section(header: Text("🔄 TaskGroup 动态并发")) {
                    Text("场景：动态创建多个任务，收集所有结果")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button("▶️ 执行 TaskGroup") {
                        viewModel.runTaskGroup()
                    }
                    .buttonStyle(.bordered)
                    
                    ForEach(viewModel.taskGroupResults, id: \.self) { result in
                        Text(result)
                            .font(.subheadline)
                            .foregroundColor(.orange)
                    }
                }
                
                // MARK: - 4. Task.detached 非结构化并发
                Section(header: Text("⚠️ Task.detached 非结构化")) {
                    Text("场景：脱离当前任务层级的独立任务（需谨慎使用）")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button("▶️ 执行 Task.detached") {
                        viewModel.runDetachedTask()
                    }
                    .buttonStyle(.bordered)
                    .foregroundColor(.red)
                    
                    Text(viewModel.detachedResult)
                        .font(.subheadline)
                        .foregroundColor(.red)
                }
                
                // MARK: - 5. @MainActor 规则演示
                Section(header: Text("🎭 @MainActor 规则")) {
                    Text("场景：演示 Task 和 Task.detached 在主线程上下文的区别")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button("▶️ 演示 @MainActor") {
                        viewModel.runMainActorDemo()
                    }
                    .buttonStyle(.bordered)
                    .foregroundColor(.purple)
                    
                    Text(viewModel.mainActorResult)
                        .font(.subheadline)
                        .foregroundColor(.purple)
                }
                
                // MARK: - 6. 对比说明
                Section(header: Text("📖 区别对比")) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Task: 基础异步任务，继承父任务优先级和上下文")
                        Text("• async let: 并发执行多个任务，自动等待所有完成")
                        Text("• TaskGroup: 动态创建任务，适合数量不确定的场景")
                        Text("• Task.detached: 独立任务，不继承父任务上下文⚠️")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                
                // MARK: - 6. 重置
                Section {
                    Button("🔄 重置") {
                        viewModel.reset()
                    }
                    .buttonStyle(.bordered)
                }
            }
            .navigationTitle("并发演示")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - ViewModel
class ConcurrencyDemoViewModel: ObservableObject {
    @Published var taskResult = ""
    @Published var asyncLetResults = [String]()
    @Published var taskGroupResults = [String]()
    @Published var detachedResult = ""
    @Published var mainActorResult = ""
    
    // 模拟异步操作
    private func fetchData(id: Int) async -> String {
        try? await Task.sleep(nanoseconds: UInt64(id) * 500_000_000)
        return "数据 \(id): 完成"
    }
    
    // MARK: - 1. Task 基础用法（继承主线程上下文）
    func runBasicTask() {
        taskResult = "正在执行..."
        
        // Task 在主线程创建，继承主线程上下文
        Task {
            let result = await fetchData(id: 1)
            // ✅ 可以直接更新 UI，因为继承了主线程上下文
            Task { @MainActor in
                self.taskResult = "✅ Task: \(result) (在主线程更新)"
            }
        }
    }
    
    // MARK: - 2. async let 并发执行
    func runAsyncLet() {
        asyncLetResults = ["正在并发执行..."]
        
        Task {
            // 同时启动多个任务
            async let result1 = fetchData(id: 1)
            async let result2 = fetchData(id: 2)
            async let result3 = fetchData(id: 3)
            
            // 等待所有任务完成
            let results = await [result1, result2, result3]
            
            Task { @MainActor in
                self.asyncLetResults = results
            }
        }
    }
    
    // MARK: - 3. TaskGroup 动态并发
    func runTaskGroup() {
        taskGroupResults = ["正在动态执行..."]
        
        Task {
            let results = await withTaskGroup(of: String.self) { group in
                // 动态添加任务
                for i in 1...5 {
                    group.addTask {
                        await self.fetchData(id: i)
                    }
                }
                
                // 收集结果
                var collected = [String]()
                
                for await result in group {
                    collected.append(result)
                }
                return collected
            }
            
            Task { @MainActor in
                self.taskGroupResults = results
            }
        }
    }
    
    // MARK: - 3. TaskGroup 动态并发
    func runGroupTask() {
        taskGroupResults = ["正在执行taskgroup"]
        
        Task {
            let results = await withTaskGroup(of: String.self) { group in
                
                for i in 1...5 {
                    group.addTask {
                        await self.fetchData(id: i)
                    }
                }
                
                var collected = [String]()
                
                for await result in group {
                    collected.append(result)
                }
                return collected
            }
            Task {
                self.taskGroupResults = results
            }
        }
    }
    
    // MARK: - 4. Task.detached 非结构化并发（不继承 MainActor）
    func runDetachedTask() {
        detachedResult = "正在执行独立任务..."
        
        // ⚠️ Task.detached 不会继承主线程上下文！
        Task.detached {
            let result = await self.fetchData(id: 1)
            
            // ❌ 不能直接更新 UI，因为不在主线程
//             self.detachedResult = result  // 这会报错！
            
            // ✅ 必须手动切回主线程
            Task { @MainActor in
                self.detachedResult = "⚠️ Detached 完成: \(result) (手动切主线程)"
            }
        }
        
        // 主任务继续执行，不等 detached 完成
        detachedResult = "主任务继续执行（不等独立任务）"
    }
    
    // MARK: - 5. @MainActor 规则演示
    func runMainActorDemo() {
        mainActorResult = "正在演示 @MainActor..."
        
        // ✅ 在主线程创建的 Task 继承主线程上下文
        Task {
            let result = await fetchData(id: 1)
            // 在 await 之后，仍然在主线程上下文中
            Task { @MainActor in
                self.mainActorResult += "\n✅ Task: 在主线程更新 UI"
            }
        }
        
        // ⚠️ Task.detached 不继承主线程上下文
        Task.detached {
            let result = await self.fetchData(id: 2)
            // 不在主线程，必须手动切换
            Task { @MainActor in
                self.mainActorResult += "\n⚠️ Detached: 需要手动切主线程"
            }
        }
    }
    
    // MARK: - 重置
    func reset() {
        taskResult = ""
        asyncLetResults = []
        taskGroupResults = []
        detachedResult = ""
        mainActorResult = ""
    }
}

// MARK: - 预览
struct ConcurrencyDemoView_Previews: PreviewProvider {
    static var previews: some View {
        ConcurrencyDemoView()
            .previewDevice("iPhone 15")
    }
}
