import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "lock.shield")
                .font(.system(size: 48))
                .foregroundStyle(.tint)
            Text("Hello, World!")
                .font(.title2.weight(.semibold))
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
