import SwiftUI
import Combine

struct TaskVsOnAppearDemoView: View {
    @StateObject private var viewModel = TaskDemoViewModel()
    @State private var switchCount = 0
    
    var body: some View {
        VStack(spacing: 20) {
            Text(".task {} vs onAppear")
                .font(.title2)
                .bold()
            
            // ⚠️ 错误场景1：onAppear 中的异步任务不会自动取消
            Section(header: Text("❌ onAppear (错误示范)")) {
                Text(viewModel.appearResult)
                    .foregroundColor(.red)
                if viewModel.isAppearRunning {
                    ProgressView("Loading...")
                }
                Button("Start onAppear Task") {
                    // ⚠️ 错误：手动调用 onAppear 中的任务，不会自动取消
                    viewModel.fetchDataWithAppear { result in
                        viewModel.appearResult = result
                    }
                }
                .buttonStyle(.bordered)
                .disabled(viewModel.isAppearRunning)
            }
            
            // ✅ 正确场景：.task {} 会自动取消异步任务
            Section(header: Text("✅ .task {} (正确示范)")) {
                Text(viewModel.taskResult)
                    .foregroundColor(.green)
                if viewModel.isTaskRunning {
                    ProgressView("Loading...")
                }
            }
            .task {
                // ✅ 正确：使用 .task 启动异步任务
                await viewModel.fetchDataWithTask()
            }
            
            // 切换视图测试取消效果
            Button("Switch Tab (\(switchCount))") {
                switchCount += 1
            }
            .buttonStyle(.borderedProminent)
            
            // ⚠️ 错误场景2：onAppear 重复执行问题
            Section(header: Text("⚠️ onAppear 重复执行")) {
                Text("Switch count: \(switchCount)")
                Text("每次切换回来，onAppear 都会重新执行")
            }
        }
        .padding()
        .navigationTitle("Task vs OnAppear")
        .onAppear {
            // ⚠️ 错误：在这里启动异步任务，视图消失时不会取消
            viewModel.fetchDataWithAppear { result in
                viewModel.appearResult = result
            }
        }
    }
}

struct StateDemoView: View {
    @State private var currentInput = ""
    @State private var taskList = [String]()
    
    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                TextField("输入新任务", text: $currentInput)
                    .textFieldStyle(.roundedBorder)
                Button("add") {
                    addTask()
                }
                .disabled(currentInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .buttonStyle(.borderedProminent)
                
                // ⚠️ 错误场景：添加重复任务导致 ForEach 标识冲突
                Button("Add Duplicate") {
                    addDuplicateTask()
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal)

            Text("任务总数：\(taskList.count)")
//                .font(.system(.headline, weight: .medium))
                .font(.subheadline)
                .foregroundColor(.secondary)

            List {
                ForEach(taskList, id: \.self) { task in
                    TaskCell(task: task) {
                        completeTask(task)
                    }
                }
                .onDelete(perform: deleteTasks)
            }
            .listStyle(.insetGrouped)
        }
        .navigationTitle("Task List")
        .onAppear() {
            
        }
        
    }

    private func addTask() {
        let trimmed = currentInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        taskList.append(trimmed)
        currentInput = ""
    }
    
    // ⚠️ 错误场景：添加重复任务，导致 ForEach 标识冲突
    private func addDuplicateTask() {
        taskList.append("Buy milk")
    }

    private func completeTask(_ task: String) {
        if let index = taskList.firstIndex(of: task) {
            taskList.remove(at: index)
        }
    }

    private func deleteTasks(at offsets: IndexSet) {
        taskList.remove(atOffsets: offsets)
    }
}

struct TaskCell: View {
    let task: String
    let onComplete: () -> Void
    @State private var isChecked = false

    var body: some View {
        HStack(spacing: 10) {
            Button(action: { isChecked.toggle() }) {
                Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isChecked ? .green : .gray)
                    .imageScale(.large)
            }
            .buttonStyle(.plain)

            Text(task)

            Spacer()

            Button("完成") {
                onComplete()
            }
            .buttonStyle(.bordered)
        }
        .padding(.vertical, 8)
    }
}

struct BindingDemoView: View {
    @State private var text = "Hello SwiftUI"

    var body: some View {
        VStack(spacing: 16) {
            Text("@Binding Demo")
                .font(.title2)
                .bold()
            BindingChildView(text: $text)
            Text("Parent text: \(text)")
                .foregroundColor(.secondary)
        }
        .padding()
        .navigationTitle("Binding")
    }
}

struct BindingChildView: View {
    @Binding var text: String

    var body: some View {
        TextField("Enter text", text: $text)
            .textFieldStyle(.roundedBorder)
            .padding(.horizontal)
    }
}

struct ObservedObjectDemoView: View {
    @StateObject private var viewModel = ObservableDemoViewModel()

    var body: some View {
        VStack(spacing: 16) {
            Text("@StateObject + @Published")
                .font(.title2)
                .bold()
            Text(viewModel.message)
                .font(.title3)
            Text("Count: \(viewModel.count)")
            Button("Increment") {
                viewModel.increment()
            }
            .buttonStyle(.borderedProminent)

            Divider()

            ObservedObjectChildView(viewModel: viewModel)
                .padding(.top, 20)
        }
        .padding()
        .navigationTitle("ObservableObject")
    }
}

struct ObservedObjectChildView: View {
    @ObservedObject var viewModel: ObservableDemoViewModel

    var body: some View {
        VStack(spacing: 10) {
            Text("@ObservedObject Child")
                .font(.headline)
            Text("Child count: \(viewModel.count)")
            Button("Child Increment") {
                viewModel.increment()
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }
}

struct AppStorageSceneStorageDemoView: View {
    @AppStorage("demoText") private var savedText = ""
    @SceneStorage("sceneText") private var sceneText = ""

    var body: some View {
        Form {
            Section(header: Text("@AppStorage")) {
                TextField("Save to UserDefaults", text: $savedText)
            }
            Section(header: Text("@SceneStorage")) {
                TextField("Save in scene state", text: $sceneText)
            }
            Section(header: Text("Current values")) {
                Text("AppStorage: \(savedText)")
                Text("SceneStorage: \(sceneText)")
            }
        }
        .navigationTitle("Storage")
    }
}

struct GestureFocusNamespaceDemoView: View {
    @GestureState private var dragOffset = CGSize.zero
    @FocusState private var textFieldFocused: Bool
    @Namespace private var boxNamespace
    @State private var isExpanded = false
    @State private var text = "Tap or drag"

    var body: some View {
        VStack(spacing: 24) {
            Text("@GestureState / @FocusState / @Namespace")
                .font(.title2)
                .bold()
                .multilineTextAlignment(.center)
                .padding(.top)

            RoundedRectangle(cornerRadius: 16)
                .fill(Color.blue.opacity(0.7))
                .matchedGeometryEffect(id: "box", in: boxNamespace)
                .frame(width: isExpanded ? 280 : 120, height: isExpanded ? 180 : 120)
                .overlay(Text(isExpanded ? "Expanded" : "Drag me").foregroundColor(.white))
                .offset(dragOffset)
                .gesture(
                    DragGesture()
                        .updating($dragOffset) { value, state, _ in
                            state = value.translation
                        }
                        .onEnded { _ in
                            isExpanded.toggle()
                        }
                )

            TextField("Focus here", text: $text)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal)
                .focused($textFieldFocused)

            Button(textFieldFocused ? "Resign focus" : "Focus text") {
                textFieldFocused.toggle()
            }
            .buttonStyle(.bordered)

            Spacer()
        }
        .padding()
        .navigationTitle("Gestures & Focus")
    }
}

struct EnvironmentDemoView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 20) {
            Text("@Environment Demo")
                .font(.title2)
                .bold()
            Text("当前配色方案: \(colorScheme == .dark ? "Dark" : "Light")")
            Button("Dismiss") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .navigationTitle("Environment")
    }
}

struct EnvironmentObjectDemoView: View {
    @EnvironmentObject private var appViewModel: DemoAppViewModel

    var body: some View {
        VStack(spacing: 16) {
            Text("@EnvironmentObject Demo")
                .font(.title2)
                .bold()
            Text(appViewModel.sharedText)
            Text("Shared count: \(appViewModel.count)")
            Button("Increment shared count") {
                appViewModel.increment()
            }
            Button("Update shared text") {
                appViewModel.updateSharedText()
            }
        }
        .padding()
        .navigationTitle("EnvironmentObject")
    }
}

// MARK: - NavigationStack 跳转异常演示
struct NavigationErrorDemoView: View {
    @Binding var path: NavigationPath
    @State private var count = 0
    
    init(path: Binding<NavigationPath>) {
        _path = path
        
    }
    
    var body: some View {
        VStack(spacing: 20) {
            Text("NavigationStack Error Demo")
                .font(.title2)
                .bold()
            
            Text("当前 count: \(count)")
            
            
            // ⚠️ 错误场景3：在视图渲染过程中触发导航
            NavigationLink(value: DemoDestination.state) {
                Text("Recursive Navigation")
            }
            .onAppear {
                
            }
        }
        .padding()
        .navigationTitle("Navigation Error")
    }
}

// MARK: - Nested EnvironmentObject demo (multi-layer)
struct EnvironmentNestedParentView: View {
    var body: some View {
        VStack(spacing: 16) {
            Text("EnvironmentObject Nested Demo")
                .font(.title2)
                .bold()
            EnvironmentNestedMiddleView()
        }
        .padding()
        .navigationTitle("EnvObject Nested")
    }
}

struct EnvironmentNestedMiddleView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("Middle View")
            EnvironmentNestedChildView()
        }
        .padding()
    }
}

struct EnvironmentNestedChildView: View {
    @EnvironmentObject private var appViewModel2: DemoAppViewModel

    var body: some View {
        VStack(spacing: 10) {
            Text("Child uses @EnvironmentObject")
                .font(.headline)
            Text(appViewModel2.sharedText)
                .font(.subheadline)
            Text("Count: \(appViewModel2.count)")
            HStack(spacing: 12) {
                Button("Inc") { appViewModel2.increment() }
                    .buttonStyle(.bordered)
                Button("Update Text") { appViewModel2.updateSharedText() }
                    .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(10)
    }
}

struct DemoPages_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            // iPhone 设备预览
            StateDemoView()
                .previewDevice("iPhone 15")
                .previewDisplayName("iPhone 15")
            
            StateDemoView()
                .previewDevice("iPhone 15 Pro Max")
                .previewDisplayName("iPhone 15 Pro Max")
            
            // 其他页面预览
            BindingDemoView()
            ObservedObjectDemoView()
            AppStorageSceneStorageDemoView()
            GestureFocusNamespaceDemoView()
            EnvironmentDemoView()
            EnvironmentObjectDemoView()
                .environmentObject(DemoAppViewModel())
            EnvironmentNestedParentView()
                .environmentObject(DemoAppViewModel())
            TaskVsOnAppearDemoView()
            CombineDemoView()
        }
    }
}
