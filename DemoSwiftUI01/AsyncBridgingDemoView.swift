import SwiftUI

// MARK: - 异步桥接演示页面
struct AsyncBridgingDemoView: View {
    @StateObject private var viewModel = AsyncBridgingViewModel()
    
    var body: some View {
        NavigationStack {
            Form {
                // MARK: - 1. 传统回调方式
                Section(header: Text("📞 传统 Completion 回调")) {
                    Text("场景：使用闭包回调获取异步结果")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button("▶️ 使用回调") {
                        viewModel.fetchWithCompletion { result in
                            DispatchQueue.main.async {
                                switch result {
                                case .success(let data):
                                    viewModel.callbackResult = "回调成功: \(data)"
                                case .failure(let error):
                                    viewModel.callbackResult = "回调失败: \(error.localizedDescription)"
                                }
                            }
                        }
                    }
                    .buttonStyle(.bordered)
                    
                    Text(viewModel.callbackResult)
                        .font(.subheadline)
                        .foregroundColor(viewModel.callbackResult.contains("成功") ? .green : .red)
                }
                
                // MARK: - 2. async/await 方式（桥接后）
                Section(header: Text("⚡ async/await 方式")) {
                    Text("场景：使用 withCheckedThrowingContinuation 桥接回调")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Button("▶️ 使用 async/await") {
                        viewModel.fetchWithAsyncAwait()
                    }
                    .buttonStyle(.bordered)
                    
                    Text(viewModel.asyncResult)
                        .font(.subheadline)
                        .foregroundColor(viewModel.asyncResult.contains("成功") ? .green : .red)
                }
                
                // MARK: - 3. 对比说明
                Section(header: Text("📖 对比")) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("• Completion 回调: 嵌套深，错误处理分散")
                        Text("• async/await: 线性代码，错误处理集中")
                        Text("• withCheckedThrowingContinuation: 桥接两者")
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
            .navigationTitle("异步桥接")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - ViewModel
class AsyncBridgingViewModel: ObservableObject {
    @Published var callbackResult = ""
    @Published var asyncResult = ""
    
    // MARK: - 1. 传统回调方式
    func fetchWithCompletion(completion: @escaping (Result<String, Error>) -> Void) {
        callbackResult = "正在请求..."
        
        // 模拟网络请求（传统回调方式）
        DispatchQueue.global().asyncAfter(deadline: .now() + 1) {
            if Bool.random() {
                completion(.success("Hello from callback!"))
            } else {
                completion(.failure(NSError(domain: "Demo", code: 404, userInfo: [NSLocalizedDescriptionKey: "网络错误"])))
            }
        }
    }
    
    // MARK: - 2. async/await 方式（桥接后）
    func fetchWithAsyncAwait() {
        asyncResult = "正在请求..."
        
        Task {
            do {
                // 使用桥接后的异步方法
                let data = try await fetchDataAsync()
                Task { @MainActor in
                    self.asyncResult = "✅ async/await 成功: \(data)"
                }
            } catch {
                Task { @MainActor in
                    self.asyncResult = "❌ async/await 失败: \(error.localizedDescription)"
                }
            }
        }
    }
    
    // MARK: - 核心：使用 withCheckedThrowingContinuation 桥接
    private func fetchDataAsync() async throws -> String {
        // 使用 withCheckedThrowingContinuation 将回调转换为 async/await
        return try await withCheckedThrowingContinuation { continuation in
            // 调用传统回调方法
            fetchWithCompletion { result in
                switch result {
                case .success(let data):
                    // 成功时传递结果
                    continuation.resume(returning: data)
                case .failure(let error):
                    // 失败时传递错误
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    // MARK: - 重置
    func reset() {
        callbackResult = ""
        asyncResult = ""
    }
}

// MARK: - 预览
struct AsyncBridgingDemoView_Previews: PreviewProvider {
    static var previews: some View {
        AsyncBridgingDemoView()
            .previewDevice("iPhone 15")
    }
}