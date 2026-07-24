import Combine
import SwiftUI

// MARK: - Combine 调试练习 ViewModel
@MainActor
class CombineDemoViewModel: ObservableObject {
    // MARK: - 输出属性
    @Published var debouncedText = ""
    @Published var filteredText = ""
    @Published var flatMapResult = ""
    @Published var passthroughOutput = ""
    @Published var currentValueOutput = ""
    @Published var errorMessage = ""
    @Published var isLoading = false
    
    // MARK: - 去重统计属性
    @Published var totalReceived = 0      // 总共收到的数据次数
    @Published var uniqueReceived = 0     // 去重后的数据次数
    @Published var history = [String]()   // 去重后的历史记录
    
    // MARK: - Subject
    let inputSubject = PassthroughSubject<String, Never>()
    let currentValueSubject = CurrentValueSubject<String, Never>("初始值")
    
    // MARK: - AnyCancellable（⚠️ 必须持有，否则订阅会立即销毁）
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        setupCombinePipelines()
    }
    
    private func setupCombinePipelines() {
        // 📊 统计总收到次数（包括重复值）
        inputSubject
            .sink { [weak self] _ in
                self?.totalReceived += 1
            }
            .store(in: &cancellables)
        
        // ✅ 基础订阅
        inputSubject
            .sink { [weak self] value in
                self?.passthroughOutput = "PassthroughSubject: \(value)"
            }
            .store(in: &cancellables)
        
        // 🚀 实战场景1: 搜索框防抖（停止输入 0.5 秒后才搜索）
        inputSubject
            .debounce(for: .seconds(0.5), scheduler: DispatchQueue.main)
            .sink { [weak self] searchText in
                self?.performSearch(query: searchText)
            }
            .store(in: &cancellables)
        
        // 🚀 实战场景2: 状态变化监听（过滤连续重复值）
        inputSubject
            .removeDuplicates()
            .sink { [weak self] value in
                self?.onStateChanged(newValue: value)
            }
            .store(in: &cancellables)
        
        // ✅ CurrentValueSubject（有初始值）
        currentValueSubject
            .sink { [weak self] value in
                self?.currentValueOutput = "CurrentValueSubject: \(value)"
            }
            .store(in: &cancellables)
        
    }
    
    // MARK: - 实战方法
    
    /// 模拟搜索请求（防抖实战）
    private func performSearch(query: String) {
        guard !query.isEmpty else {
            debouncedText = ""
            return
        }
        
        debouncedText = "🔍 正在搜索: '\(query)'..."
        
        DispatchQueue.global().asyncAfter(deadline: .now() + 1) { [weak self] in
            DispatchQueue.main.async {
                let resultCount = query.count * 10
                self?.debouncedText = "✅ 搜索完成: 找到 \(resultCount) 个关于 '\(query)' 的结果"
            }
        }
    }
    
    /// 状态变化处理（去重实战）
    private func onStateChanged(newValue: String) {
        uniqueReceived += 1
        history.append(newValue)
        filteredText = "🔄 状态更新: \(newValue) (去重后第 \(uniqueReceived) 次)"
    }
    
    // MARK: - ⚠️ flatMap 错误场景演示
    func fetchDataWithFlatMap(input: String) {
        isLoading = true
        errorMessage = ""
        
        Just(input)
            .flatMap { [weak self] input -> AnyPublisher<String, Error> in
                self?.fetchRemoteData(input: input) ?? Fail(error: NSError(domain: "CombineDemo", code: -1, userInfo: nil)).eraseToAnyPublisher()
            }
            .receive(on: DispatchQueue.main)
            .sink(receiveCompletion: { [weak self] completion in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    self?.errorMessage = "FlatMap Error: \(error.localizedDescription)"
                }
            }, receiveValue: { [weak self] result in
                self?.flatMapResult = "FlatMap Result: \(result)"
            })
            .store(in: &cancellables)
    }
    
    // MARK: - ⚠️ flatMap 错误中断演示（持续数据流）
    @Published var flatMapStreamActive = false
    @Published var flatMapHistory = [String]()
    private var flatMapStreamCancellable: AnyCancellable?
    
    func startFlatMapStream() {
        flatMapHistory.removeAll()
        flatMapStreamActive = true
        
        // 创建一个持续的数据流
        let streamSubject = PassthroughSubject<String, Never>()
        
        // ✅ 使用 catch 捕获错误，管道不会中断
        flatMapStreamCancellable = streamSubject
            .flatMap { [weak self] input -> AnyPublisher<String, Never> in
                // 使用空合运算符处理 [weak self]
                self?.fetchRemoteData(input: input)
                    .catch { Just("❌ Error: \($0.localizedDescription)").eraseToAnyPublisher() }
                    .eraseToAnyPublisher()
                ?? Just("❌ Self is nil").eraseToAnyPublisher()
            }
            .receive(on: DispatchQueue.main)
            .sink(receiveCompletion: { [weak self] completion in
                self?.flatMapStreamActive = false
                if case .failure(let error) = completion {
                    self?.flatMapHistory.append("❌ 管道中断: \(error.localizedDescription)")
                } else {
                    self?.flatMapHistory.append("✅ 管道正常结束")
                }
            }, receiveValue: { [weak self] result in
                self?.flatMapHistory.append("✅ \(result)")
            })
        
        // 保存 streamSubject 以便后续发送数据
        self.flatMapStreamSubject = streamSubject
    }
    
    private var flatMapStreamSubject: PassthroughSubject<String, Never>?
    
    func sendToFlatMapStream(_ value: String) {
        flatMapStreamSubject?.send(value)
    }
    
    func stopFlatMapStream() {
        flatMapStreamSubject?.send(completion: .finished)
        flatMapStreamCancellable?.cancel()
        flatMapStreamActive = false
    }
    
    // 模拟远程数据请求（可能失败）
    private func fetchRemoteData(input: String) -> AnyPublisher<String, Error> {
        let delay = Double.random(in: 0.5...2.0)
        
        return Future<String, Error> { promise in
            DispatchQueue.global().asyncAfter(deadline: .now() + delay) {
                if Bool.random() {
                    promise(.success("Success: \(input) processed"))
                } else {
                    promise(.failure(NSError(domain: "CombineDemo", code: 404, userInfo: [NSLocalizedDescriptionKey: "Network error"])))
                }
            }
        }
        .eraseToAnyPublisher()
    }
    
    // MARK: - 发送数据到 Subject
    func sendToPassthrough(_ value: String) {
        inputSubject.send(value)
    }
    
    func sendToCurrentValue(_ value: String) {
        currentValueSubject.send(value)
    }
    
    // MARK: - 手动取消所有订阅
    func cancelAllSubscriptions() {
        cancellables.removeAll()
        errorMessage = "All subscriptions cancelled"
    }
    
    // MARK: - 重置状态
    func reset() {
        debouncedText = ""
        filteredText = ""
        flatMapResult = ""
        passthroughOutput = ""
        currentValueOutput = "CurrentValueSubject: 初始值"
        errorMessage = ""
        isLoading = false
        totalReceived = 0
        uniqueReceived = 0
        history.removeAll()
        cancellables.removeAll()
        setupCombinePipelines()
    }
}