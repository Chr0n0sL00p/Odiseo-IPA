import SwiftUI

@main
struct OdiseoApp: App {
  @StateObject private var store = OdiseoStore()

  var body: some Scene {
    WindowGroup {
      ZStack {
        TabView {
          COOView(store: store)
            .tabItem {
              Label("COO · Groq", systemImage: "bubble.left.and.bubble.right.fill")
            }
          TerminalView(store: store)
            .tabItem {
              Label("Terminal · AGY", systemImage: "terminal.fill")
            }
          EcosystemView(store: store)
            .tabItem {
              Label("Ecosistema", systemImage: "slider.horizontal.3")
            }
        }
        .tint(.orange)

        if let toast = store.statusToast {
          VStack {
            Text(toast)
              .font(.caption.weight(.semibold))
              .foregroundColor(.white)
              .padding(.horizontal, 14)
              .padding(.vertical, 8)
              .background(Color.black.opacity(0.82))
              .clipShape(Capsule())
              .padding(.top, 10)
            Spacer()
          }
          .transition(.move(edge: .top).combined(with: .opacity))
        }

        if store.isLocked {
          VStack(spacing: 16) {
            Image(systemName: "lock.fill")
              .font(.system(size: 40))
              .foregroundColor(.orange)
            Text("Odiseo Bloqueado")
              .font(.title3.weight(.bold))
            Text("Autenticación biométrica requerida")
              .font(.caption)
              .foregroundColor(.secondary)
            Button {
              store.authenticateWithBiometrics()
            } label: {
              Label("Desbloquear con Face ID", systemImage: "faceid")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.orange)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
          }
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .background(Color(.systemBackground))
          .onAppear {
            store.authenticateWithBiometrics()
          }
        }
      }
    }
  }
}
