import SwiftUI

struct TerminalView: View {
  @ObservedObject var store: OdiseoStore
  @State private var promptText = ""
  @State private var target = "odiseo"

  private let quickChecks: [(label: String, icon: String)] = [
    ("Estado RAM", "cpu"),
    ("Logs servicios", "doc.text"),
    ("Puertos", "shield"),
  ]

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        Picker("Destino", selection: $target) {
          Text("Odiseo (Debian)").tag("odiseo")
          Text("PC Ryzen (Snow)").tag("ryzen")
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)

        ScrollViewReader { proxy in
          ScrollView {
            LazyVStack(spacing: 12) {
              ForEach(store.terminalMessages) { msg in
                terminalBubble(msg)
                  .id(msg.id)
              }
              if store.isSendingTerminal {
                HStack(spacing: 8) {
                  ProgressView().scaleEffect(0.85)
                  Text("Antigravity ejecutando en \(target.uppercased())...")
                    .font(.caption.monospaced())
                    .foregroundColor(.secondary)
                  Spacer()
                }
                .padding(.horizontal, 14)
              }
            }
            .padding(14)
          }
          .onChange(of: store.terminalMessages.count) { _ in
            if let last = store.terminalMessages.last {
              withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
            }
          }
        }

        // Composer (100% SF Symbols)
        VStack(spacing: 8) {
          ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
              ForEach(quickChecks, id: \.label) { item in
                Button {
                  store.sendTerminalPrompt(item.label, target: target)
                } label: {
                  Label(item.label, systemImage: item.icon)
                    .font(.caption.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)
              }
            }
            .padding(.horizontal, 12)
          }

          HStack(spacing: 8) {
            TextField("Prompt o diagnóstico en \(target)...", text: $promptText)
              .font(.system(.subheadline, design: .monospaced))
              .textFieldStyle(.plain)
              .padding(.horizontal, 12)
              .padding(.vertical, 8)
              .background(Color(.secondarySystemBackground))
              .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
              .submitLabel(.send)
              .onSubmit { submit() }

            Button {
              submit()
            } label: {
              Image(systemName: "arrow.up.circle.fill")
                .font(.system(size: 28))
                .foregroundColor(.indigo)
            }
            .disabled(promptText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || store.isSendingTerminal)
          }
          .padding(.horizontal, 12)
          .padding(.bottom, 10)
        }
        .padding(.top, 8)
        .background(Color(.systemBackground))
        .overlay(Divider(), alignment: .top)
      }
      .navigationTitle("Terminal · Ingeniero")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .navigationBarTrailing) {
          Text("ANTIGRAVITY")
            .font(.caption2.weight(.bold))
            .foregroundColor(.indigo)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.indigo.opacity(0.15))
            .clipShape(Capsule())
        }
      }
    }
  }

  private func submit() {
    let txt = promptText
    promptText = ""
    store.sendTerminalPrompt(txt, target: target)
  }

  @ViewBuilder
  private func terminalBubble(_ msg: TerminalMessage) -> some View {
    if msg.isUser {
      HStack {
        Spacer(minLength: 40)
        Text(msg.output)
          .font(.system(.footnote, design: .monospaced))
          .foregroundColor(.white)
          .padding(.horizontal, 12)
          .padding(.vertical, 9)
          .background(Color.indigo)
          .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
      }
    } else {
      VStack(alignment: .leading, spacing: 6) {
        HStack {
          Text(msg.title)
            .font(.caption.weight(.bold))
          Spacer()
          Text(msg.tool)
            .font(.caption2.monospaced())
            .foregroundColor(.secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color(.tertiarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        Text(msg.output)
          .font(.system(.caption, design: .monospaced))
          .textSelection(.enabled)
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(10)
          .background(Color(.tertiarySystemBackground))
          .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
      }
      .padding(12)
      .background(Color(.secondarySystemBackground))
      .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
  }
}
