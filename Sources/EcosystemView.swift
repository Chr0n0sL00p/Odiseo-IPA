import SwiftUI

struct EcosystemView: View {
  @ObservedObject var store: OdiseoStore

  var body: some View {
    NavigationStack {
      List {
        Section("PC Ryzen (Snow)") {
          HStack {
            Label("Estado", systemImage: "desktopcomputer")
            Spacer()
            Text(store.ecosystem.ryzenOnline ? "Encendido" : "Apagado / Inactivo")
              .font(.caption.weight(.semibold))
              .foregroundColor(store.ecosystem.ryzenOnline ? .green : .secondary)
          }
          HStack(spacing: 12) {
            Button {
              store.runEcosystemAction("ryzen_wol")
            } label: {
              Label("Wake-on-LAN", systemImage: "power")
                .font(.caption.weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(Color.orange)
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)

            Button {
              store.runEcosystemAction("ryzen_shutdown")
            } label: {
              Label("Apagar", systemImage: "power.circle")
                .font(.caption.weight(.bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(Color(.tertiarySystemBackground))
                .foregroundColor(.red)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
          }
        }

        Section("Domótica") {
          HStack {
            Label("Luz Tramontina", systemImage: store.ecosystem.lightOn ? "lightbulb.fill" : "lightbulb")
              .foregroundColor(store.ecosystem.lightOn ? .orange : .primary)
            Spacer()
            Button {
              store.runEcosystemAction("light_toggle")
            } label: {
              Text(store.ecosystem.lightOn ? "Encendida" : "Apagada")
                .font(.caption.weight(.bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(store.ecosystem.lightOn ? Color.orange : Color(.tertiarySystemBackground))
                .foregroundColor(store.ecosystem.lightOn ? .white : .primary)
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
          }
        }

        Section("Servidor Odiseo") {
          VStack(alignment: .leading, spacing: 6) {
            HStack {
              Label("Memoria RAM", systemImage: "server.rack")
              Spacer()
              Text(String(format: "%.2f / %.2f GiB (%d%%)", store.ecosystem.usedGB, store.ecosystem.totalGB, store.ecosystem.ramPct))
                .font(.caption.monospaced())
                .foregroundColor(.secondary)
            }
            ProgressView(value: Double(store.ecosystem.ramPct), total: 100.0)
              .tint(store.ecosystem.ramPct > 80 ? .red : .green)
          }
          serviceRow("odiseo-bot (Telegram)", active: store.ecosystem.botActive)
          serviceRow("odiseo-music (Orfeo)", active: store.ecosystem.musicActive)
          serviceRow("odiseo-memory (:4700)", active: store.ecosystem.memoryActive)
        }

        Section("Orfeo Connect") {
          HStack {
            Label(
              store.ecosystem.orfeoTitle.isEmpty ? "Sin reproducción activa" : store.ecosystem.orfeoTitle,
              systemImage: "hifispeaker.2"
            )
            .lineLimit(1)
            Spacer()
            Button {
              store.runEcosystemAction("orfeo_toggle")
            } label: {
              Image(systemName: store.ecosystem.orfeoPlaying ? "pause.circle.fill" : "play.circle.fill")
                .font(.title2)
                .foregroundColor(.orange)
            }
            .buttonStyle(.plain)
          }
        }

        Section("Conexión y Seguridad") {
          TextField("URL Servidor Odiseo", text: $store.serverURL)
            .font(.caption.monospaced())
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
          Toggle(isOn: $store.relayToTelegram) {
            Label("Reflejar mensajes al bot de Telegram", systemImage: "arrow.triangle.2.circlepath")
          }
          Toggle(isOn: $store.faceIDEnabled) {
            Label("Bloquear con Face ID", systemImage: "faceid")
          }
        }
      }
      .navigationTitle("Ecosistema")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .navigationBarTrailing) {
          Button {
            store.refreshEcosystem()
          } label: {
            Image(systemName: "arrow.clockwise")
          }
        }
      }
      .onAppear {
        store.refreshEcosystem()
      }
      .refreshable {
        store.refreshEcosystem()
      }
    }
  }

  private func serviceRow(_ name: String, active: Bool) -> some View {
    HStack {
      Text(name).font(.footnote)
      Spacer()
      Image(systemName: active ? "checkmark.circle.fill" : "xmark.circle.fill")
        .foregroundColor(active ? .green : .red)
    }
  }
}
