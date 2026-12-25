import SwiftUI
import UIKit

struct COOView: View {
  @ObservedObject var store: OdiseoStore
  @State private var inputText = ""
  @State private var copiedId: UUID? = nil

  private let quickCommands: [(cmd: String, icon: String)] = [
    ("/ruta", "map"),
    ("/musica ", "music.note"),
    ("/escuchado", "chart.bar"),
    ("/inbox", "tray"),
    ("/luz", "lightbulb"),
    ("/voz ", "waveform"),
  ]

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        ScrollViewReader { proxy in
          ScrollView {
            LazyVStack(spacing: 12) {
              ForEach(store.cooMessages) { msg in
                messageRow(msg)
                  .id(msg.id)
              }
              if store.isSendingCOO {
                HStack(spacing: 8) {
                  ProgressView()
                    .scaleEffect(0.85)
                  Text("Groq procesando...")
                    .font(.caption)
                    .foregroundColor(.secondary)
                  Spacer()
                }
                .padding(.horizontal, 14)
              }
            }
            .padding(14)
          }
          .onChange(of: store.cooMessages.count) { _ in
            if let last = store.cooMessages.last {
              withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
            }
          }
        }

        // Composer (100% SF Symbols vector icons, zero emojis)
        VStack(spacing: 8) {
          ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
              ForEach(quickCommands, id: \.cmd) { item in
                Button {
                  if item.cmd.hasSuffix(" ") {
                    inputText = item.cmd
                  } else {
                    store.sendCOOMessage(item.cmd)
                  }
                } label: {
                  Label(item.cmd.trimmingCharacters(in: .whitespaces), systemImage: item.icon)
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
            Button {
              store.toggleVoiceRecording()
            } label: {
              Image(systemName: store.isRecording ? "stop.circle.fill" : "mic.fill")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(store.isRecording ? .red : .primary)
                .frame(width: 36, height: 36)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            TextField("Escribe al COO (Groq)...", text: $inputText)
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
              Image(systemName: "paperplane.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 36, height: 36)
                .background(Color.orange)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || store.isSendingCOO)
          }
          .padding(.horizontal, 12)
          .padding(.bottom, 10)
        }
        .padding(.top, 8)
        .background(Color(.systemBackground))
        .overlay(Divider(), alignment: .top)
      }
      .navigationTitle("J.A.R.V.I.S. · COO")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .navigationBarTrailing) {
          Text("GROQ · 0 AGY")
            .font(.caption2.weight(.bold))
            .foregroundColor(.orange)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.orange.opacity(0.15))
            .clipShape(Capsule())
        }
      }
    }
  }

  private func submit() {
    let txt = inputText
    inputText = ""
    store.sendCOOMessage(txt)
  }

  @ViewBuilder
  private func messageRow(_ msg: COOMessage) -> some View {
    if msg.isUser {
      HStack {
        Spacer(minLength: 48)
        Text(msg.text)
          .font(.subheadline)
          .foregroundColor(.white)
          .padding(.horizontal, 13)
          .padding(.vertical, 9)
          .background(Color.orange)
          .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
      }
    } else if msg.type == "ruta" {
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          Label("Formato /ruta · Streat Burger", systemImage: "map")
            .font(.caption.weight(.bold))
          Spacer()
          Button {
            UIPasteboard.general.string = msg.rawCopy.isEmpty ? msg.text : msg.rawCopy
            copiedId = msg.id
            store.showToast("Ruta copiada al portapapeles")
          } label: {
            Label(copiedId == msg.id ? "Copiado" : "Copiar", systemImage: copiedId == msg.id ? "checkmark" : "doc.on.doc")
              .font(.caption2.weight(.semibold))
              .padding(.horizontal, 8)
              .padding(.vertical, 4)
              .background(Color(.tertiarySystemBackground))
              .clipShape(Capsule())
          }
          .buttonStyle(.plain)
        }
        Text(msg.text)
          .font(.footnote)
          .textSelection(.enabled)
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(10)
          .background(Color(.tertiarySystemBackground))
          .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
      }
      .padding(12)
      .background(Color(.secondarySystemBackground))
      .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    } else if msg.type == "voice" && !msg.audioURL.isEmpty {
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          Label("Voz J.A.R.V.I.S. (Piper)", systemImage: "waveform")
            .font(.caption.weight(.bold))
          Spacer()
          Text(msg.timestamp)
            .font(.caption2)
            .foregroundColor(.secondary)
        }
        HStack(spacing: 12) {
          Button {
            store.playVoiceMessage(msg)
          } label: {
            Image(systemName: store.playingAudioId == msg.id ? "pause.fill" : "play.fill")
              .font(.system(size: 14, weight: .bold))
              .foregroundColor(.white)
              .frame(width: 34, height: 34)
              .background(Color.orange)
              .clipShape(Circle())
          }
          Text(msg.text)
            .font(.footnote)
            .foregroundColor(.secondary)
            .italic()
        }
      }
      .padding(12)
      .background(Color(.secondarySystemBackground))
      .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    } else {
      HStack {
        VStack(alignment: .leading, spacing: 4) {
          Text(msg.text)
            .font(.subheadline)
            .textSelection(.enabled)
          Text(msg.timestamp)
            .font(.caption2)
            .foregroundColor(.secondary)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 9)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        Spacer(minLength: 32)
      }
    }
  }
}
