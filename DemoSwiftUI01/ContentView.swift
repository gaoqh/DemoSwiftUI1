import SwiftUI

struct ContentView: View {
    @State private var path = NavigationPath()
    
    var body: some View {
        NavigationStack(path: $path) {
            List {
                NavigationLink("@State", value: DemoDestination.state)
                NavigationLink("@Binding", value: DemoDestination.binding)
                NavigationLink("@StateObject + @Published", value: DemoDestination.observedObject)
                NavigationLink("NavigationStack Error", value: DemoDestination.navigationError)
                NavigationLink(".task {} vs onAppear", value: DemoDestination.taskVsOnAppear)
                NavigationLink("Combine Debug", value: DemoDestination.combine)
                NavigationLink("Structured Concurrency", value: DemoDestination.concurrency)
            }
            .navigationTitle("SwiftUI Demo Pages")
            .navigationDestination(for: DemoDestination.self) { destination in
                switch destination {
                case .state:
                    StateDemoView()
                case .binding:
                    BindingDemoView()
                case .observedObject:
                    ObservedObjectDemoView()
                case .navigationError:
                    NavigationErrorDemoView(path: $path)
                case .taskVsOnAppear:
                    TaskVsOnAppearDemoView()
                case .combine:
                    CombineDemoView()
                case .concurrency:
                    ConcurrencyDemoView()
                }
            }
        }
    }
}

// 导航目标枚举
enum DemoDestination: Hashable {
    case state
    case binding
    case observedObject
    case navigationError
    case taskVsOnAppear
    case combine
    case concurrency
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}