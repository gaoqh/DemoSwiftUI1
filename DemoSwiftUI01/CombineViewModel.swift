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
    
    // MARK: - Subject
    let inputSubject = PassthroughSubject<String, Never>()
    let currentValueSubject = CurrentValueSubject<String, Never>("初始值")
    
    // MARK: - AnyCancellable（⚠️ 必须持有，否则订阅会立即销毁）
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        setupCombinePipelines()
    }
    
    private func setupCombinePipelines() {
        // ⚠️ 错误场景1：忘记持有 AnyCancellable（取消注释看看效果）
        // inputSubject
        //     .sink { print("Received: \($0)") }
        
        // ✅ 正确：持有 AnyCancellable
        inputSubject
            .sink { [weak self] value in
                self?.passthroughOutput = "PassthroughSubject: \(value)"
            }
            .store(in: &cancellables)
        
        // ✅ 防抖 debounce 实战场景
        inputSubject
            .debounce(for: .seconds(0.5), scheduler: DispatchQueue.main)
            .sink { [weak self] value in
                self?.debouncedText = "Debounced: \(value)"
            }
            .store(in: &cancellables)
        
        // ✅ 过滤 removeDuplicates 实战场景
        inputSubject
            .removeDuplicates()
            .sink { [weak self] value in
                self?.filteredText = "Filtered: \(value)"
            }
            .store(in: &cancellables)
        
        // ✅ CurrentValueSubject（有初始值）
        currentValueSubject
            .sink { [weak self] value in
                self?.currentValueOutput = "CurrentValueSubject: \(value)"
            }
            .store(in: &cancellables)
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
                    // ⚠️ flatMap 遇到 Error 会中断整条数据流
                    self?.errorMessage = "FlatMap Error: \(error.localizedDescription)"
                }
            }, receiveValue: { [weak self] result in
                self?.flatMapResult = "FlatMap Result: \(result)"
            })
            .store(in: &cancellables)
    }
    
    // 模拟远程数据请求（可能失败）
    private func fetchRemoteData(input: String) -> AnyPublisher<String, Error> {
        let delay = Double.random(in: 0.5...2.0)
        
        return Future<String, Error> { promise in
            DispatchQueue.global().asyncAfter(deadline: .now() + delay) {
                // 50% 概率失败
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
        // 重新设置 Combine 管道
        cancellables.removeAll()
        setupCombinePipelines()
    }
}
