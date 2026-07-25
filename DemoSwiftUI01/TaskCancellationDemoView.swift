import SwiftUI

// MARK: - 任务取消机制演示页面
struct TaskCancellationDemoView: View {
    @StateObject private var viewModel = TaskCancellationViewModel()
    @State private var isShowingDetail = false
    
    var body: some View {
        NavigationStack {
            Form {
                // MARK: - 1. 手动任务取消
                Section(header: Text("✋ 手动任务取消")) {
                    Text("场景：手动取消一个长时间运行的任务")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    HStack {
                        Button(viewModel.isTaskRunning ? "⏹️ 取消任务" : "▶️ 启动任务") {
                            if viewModel.isTaskRunning {
                                viewModel.cancelTask()
                            } else {
                                viewModel.startLongRunningTask()
                            }
                        }
                        .buttonStyle(.bordered)
                        .foregroundColor(viewModel.isTaskRunning ? .red : .blue)
                    }
                    
                    Text(viewModel.taskStatus)
                        .font(.subheadline)
                        .foregroundColor(viewModel.taskStatus.contains("取消") ? .red : .green)
                    
                    Text("进度: \(viewModel.progress)%")
                        .font(.subheadline)
                }
                
                // MARK: - 2. .task 修饰符自动取消
                Section(header: Text("🔄 .task 修饰符自动取消")) {
                    Text("场景：导航到详情页后，原页面的 .task 自动取消")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button("▶️ 跳转到详情页") {
                        isShowingDetail = true
                    }
                    .buttonStyle(.bordered)
                    
                    Text(viewModel.parentTaskStatus)
                        .font(.subheadline)
                        .foregroundColor(.orange)
                }
                
                // MARK: - 3. 解释说明
                Section(header: Text("📖 关键概念")) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Task.cancel(): 手动取消任务")
                        Text("• Task.isCancelled: 检查任务是否被取消")
                        Text("• .task: 视图出现时启动，销毁时自动取消")
                        Text("• withTaskCancellationHandler: 自定义取消处理")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                
                // MARK: - 4. 重置
                Section {
                    Button("🔄 重置") {
                        viewModel.reset()
                    }
                    .buttonStyle(.bordered)
                }
            }
            .navigationTitle("任务取消")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $isShowingDetail) {
                // 详情页
                NavigationStack {
                    Form {
                        Section {
                            Text("这是详情页")
                                .font(.title)
                            
                            Text("返回上一页后，原页面的 .task 会自动取消")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .navigationTitle("详情页")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("返回") {
                                isShowingDetail = false
                            }
                        }
                    }
                }
            }
            // ⚠️ .task 修饰符：视图出现时启动，销毁时自动取消
            .task {
                await viewModel.runParentTask()
            }
        }
    }
}

// MARK: - ViewModel
class TaskCancellationViewModel: ObservableObject {
    @Published var isTaskRunning = false
    @Published var taskStatus = ""
    @Published var progress = 0
    @Published var parentTaskStatus = ""
    
    private var longRunningTask: Task<Void, Never>?
    
    // MARK: - 1. 手动任务取消
    func startLongRunningTask() {
        isTaskRunning = true
        taskStatus = "任务正在运行..."
        progress = 0
        
        // 创建任务
        longRunningTask = Task {
            for i in 1...100 {
                // ⚠️ 检查任务是否被取消
                if Task.isCancelled {
                    Task { @MainActor in
                        self.taskStatus = "❌ 任务已取消"
                        self.isTaskRunning = false
                    }
                    return
                }
                
                // 模拟工作
                try? await Task.sleep(nanoseconds: 100_000_000)
                
                Task { @MainActor in
                    self.progress = i
                    self.taskStatus = "任务进行中: \(i)%"
                }
            }
            
            // 任务完成
            Task { @MainActor in
                self.taskStatus = "✅ 任务完成"
                self.isTaskRunning = false
            }
        }
    }
    
    func cancelTask() {
        // ⚠️ 取消任务
        longRunningTask?.cancel()
    }
    
    // MARK: - 2. .task 修饰符演示
    func runParentTask() async {
        parentTaskStatus = "父页面 .task 启动"
        
        for i in 1...10 {
            // ⚠️ 检查任务是否被取消（视图销毁时自动取消）
            if Task.isCancelled {
                parentTaskStatus = "❌ 父页面 .task 已取消"
                return
            }
            
            try? await Task.sleep(nanoseconds: 500_000_000)
            
            parentTaskStatus = "父页面 .task 运行中 (\(i)/10)"
        }
        
        parentTaskStatus = "✅ 父页面 .task 完成"
    }
    
    // MARK: - 重置
    func reset() {
        longRunningTask?.cancel()
        isTaskRunning = false
        taskStatus = ""
        progress = 0
        parentTaskStatus = ""
    }
}

// MARK: - 预览
struct TaskCancellationDemoView_Previews: PreviewProvider {
    static var previews: some View {
        TaskCancellationDemoView()
            .previewDevice("iPhone 15")
    }
}