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
                
                // MARK: - 2. debounce 防抖
                Section(header: Text("✅ debounce 防抖 (0.5s)")) {
                    Text(viewModel.debouncedText)
                        .foregroundColor(.green)
                        .font(.subheadline)
                }
                
                // MARK: - 3. removeDuplicates 过滤重复
                Section(header: Text("✅ removeDuplicates 去重")) {
                    Text(viewModel.filteredText)
                        .foregroundColor(.orange)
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
                
                // MARK: - 7. 数据流链路说明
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