import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationView {
            List {
                NavigationLink("@State", destination: StateDemoView())
                NavigationLink("@Binding", destination: BindingDemoView())
                NavigationLink("@StateObject + @Published", destination: ObservedObjectDemoView())
                NavigationLink("@AppStorage / @SceneStorage", destination: AppStorageSceneStorageDemoView())
                NavigationLink("@GestureState / @FocusState / @Namespace", destination: GestureFocusNamespaceDemoView())
                NavigationLink("@Environment", destination: EnvironmentDemoView())
                NavigationLink("@EnvironmentObject", destination: EnvironmentObjectDemoView())
                NavigationLink("EnvironmentObject (Nested)", destination: EnvironmentNestedParentView())
            }
            .navigationTitle("SwiftUI Demo Pages")
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
