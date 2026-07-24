import SwiftUI
import Combine

// MARK: - Combine 调试练习页面
struct CombineDemoView: View {
    @StateObject private var viewModel = CombineDemoViewModel()
    @State private var inputText = ""
    
    var body: some View {
        NavigationStack {
            Form {
                // MARK: - 1. AnyCancellable 持有问题
                Section(header: Text("⚠️ 坑点1: AnyCancellable 持有")) {
                    TextField("输入文本", text: $inputText)
                    
                    Button("Send to PassthroughSubject") {
                        viewModel.sendToPassthrough(inputText)
                    }
                    .buttonStyle(.bordered)
                    
                    Text(viewModel.passthroughOutput)
                        .foregroundColor(.blue)
                        .font(.subheadline)
                }
                
                // MARK: - 4. PassthroughSubject vs CurrentValueSubject
                Section(header: Text("📚 Subject 对比")) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("PassthroughSubject (无初始值):")
                            .font(.caption)
                        Text(viewModel.passthroughOutput.isEmpty ? "等待输入..." : viewModel.passthroughOutput)
                            .font(.subheadline)
                        
                        Divider()
                        
                        Text("CurrentValueSubject (有初始值):")
                            .font(.caption)
                        Text(viewModel.currentValueOutput)
                            .font(.subheadline)
                        
                        Button("Update CurrentValueSubject") {
                            viewModel.sendToCurrentValue("更新值: \(Date().formatted(.dateTime.second()))")
                        }
                        .buttonStyle(.bordered)
                        .padding(.top, 8)
                    }
                }
                
                // MARK: - 5. flatMap Error 中断问题
                Section(header: Text("⚠️ 坑点2: flatMap Error 中断")) {
                    Button("Fetch Data (50% 失败概率)") {
                        viewModel.fetchDataWithFlatMap(input: inputText)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.isLoading)
                    
                    if viewModel.isLoading {
                        ProgressView("Loading...")
                    }
                    
                    Text(viewModel.flatMapResult)
                        .foregroundColor(.green)
                        .font(.subheadline)
                    
                    if !viewModel.errorMessage.isEmpty {
                        Text(viewModel.errorMessage)
                            .foregroundColor(.red)
                            .font(.subheadline)
                    }
                }
                
                // MARK: - 6. 控制订阅
                Section(header: Text("🔧 订阅控制")) {
                    Button("Cancel All Subscriptions") {
                        viewModel.cancelAllSubscriptions()
                    }
                    .buttonStyle(.bordered)
                    .foregroundColor(.red)
                    
                    Button("Reset") {
                        viewModel.reset()
                        inputText = ""
                    }
                    .buttonStyle(.bordered)
                }
                
                // MARK: - 7. ⚠️ flatMap 错误中断演示
                Section(header: Text("⚠️ 实战: flatMap 错误中断")) {
                    Text("场景说明: flatMap 内部子 Publisher 失败会中断整条数据流")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    HStack {
                        Button(viewModel.flatMapStreamActive ? "⏹️ 停止" : "▶️ 开始") {
                            if viewModel.flatMapStreamActive {
                                viewModel.stopFlatMapStream()
                            } else {
                                viewModel.startFlatMapStream()
                            }
                        }
                        .buttonStyle(.bordered)
                        
                        Button("📤 发送数据") {
                            viewModel.sendToFlatMapStream("request-\(Date().timeIntervalSince1970)")
                        }
                        .buttonStyle(.bordered)
                        .disabled(!viewModel.flatMapStreamActive)
                    }
                    
                    // 历史记录
                    if !viewModel.flatMapHistory.isEmpty {
                        Text("数据流历史:")
                            .font(.caption)
                        ForEach(viewModel.flatMapHistory, id: \.self) { item in
                            Text(item)
                                .font(.caption)
                                .foregroundColor(item.contains("❌") ? .red : .green)
                        }
                    } else {
                        Text("点击 '开始' 启动数据流，然后点击 '发送数据'")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                // MARK: - 8. 数据流链路说明
                Section(header: Text("📖 数据流链路")) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("1. TextField → @State inputText")
                        Text("2. Button → PassthroughSubject.send()")
                        Text("3. Subject → Operator (debounce/removeDuplicates)")
                        Text("4. Operator → Subscriber (sink)")
                        Text("5. sink → @Published → View 更新")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Combine Demo")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - 预览
struct CombineDemoView_Previews: PreviewProvider {
    static var previews: some View {
        CombineDemoView()
            .previewDevice("iPhone 15")
    }
}