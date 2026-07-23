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
                    NavigationErrorDemoView(path: $path)  // ❌ 错误场景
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
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}