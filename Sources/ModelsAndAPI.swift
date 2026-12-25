import AVFoundation
import Foundation
import LocalAuthentication
import SwiftUI
import UserNotifications

// MARK: - Models

struct COOMessage: Identifiable {
  let id = UUID()
  let isUser: Bool
  let type: String // "text", "ruta", "voice"
  let text: String
  let rawCopy: String
  let audioURL: String
  let timestamp: String
}

struct TerminalMessage: Identifiable {
  let id = UUID()
  let isUser: Bool
  let target: String
  let tool: String
  let title: String
  let output: String
  let timestamp: String
}

struct EcosystemState {
  var usedGB: Double = 0
  var totalGB: Double = 3.7
  var ramPct: Int = 0
  var botActive: Bool = true
  var musicActive: Bool = true
  var memoryActive: Bool = true
  var ryzenOnline: Bool = false
  var lightOn: Bool = false
  var orfeoTitle: String = ""
  var orfeoArtist: String = ""
  var orfeoPlaying: Bool = false
}

// MARK: - Store & API Client

@MainActor
final class OdiseoStore: NSObject, ObservableObject {
  @AppStorage("odiseo_server_url") var serverURL: String = "https://odiseo.tail89ed04.ts.net:4570"
  @AppStorage("odiseo_relay_telegram") var relayToTelegram: Bool = true
  @AppStorage("odiseo_faceid_enabled") var faceIDEnabled: Bool = false

  @Published var isLocked: Bool = false
  @Published var cooMessages: [COOMessage] = [
    COOMessage(
      isUser: false,
      type: "text",
      text: "👋 Hola Abraham. Soy J.A.R.V.I.S. (COO · 100% Groq, 0 tokens Antigravity). Conectado directo a Odiseo sobre Tailscale.",
      rawCopy: "",
      audioURL: "",
      timestamp: "Ahora"
    )
  ]
  @Published var terminalMessages: [TerminalMessage] = [
    TerminalMessage(
      isUser: false,
      target: "odiseo",
      tool: "antigravity · ready",
      title: "Terminal DevSecOps aislada",
      output: "Selecciona Odiseo o PC Ryzen arriba y envía un prompt o diagnóstico rápido.",
      timestamp: "Ahora"
    )
  ]
  @Published var ecosystem = EcosystemState()
  @Published var isSendingCOO = false
  @Published var isSendingTerminal = false
  @Published var isRecording = false
  @Published var playingAudioId: UUID? = nil
  @Published var statusToast: String? = nil

  private var audioRecorder: AVAudioRecorder?
  private var recordingURL: URL?
  private var audioPlayer: AVAudioPlayer?

  override init() {
    super.init()
    if faceIDEnabled {
      isLocked = true
    }
    requestNotificationPermission()
  }

  private func nowHHMM() -> String {
    let f = DateFormatter()
    f.dateFormat = "HH:mm"
    return f.string(from: Date())
  }

  func showToast(_ msg: String) {
    statusToast = msg
    Task {
      try? await Task.sleep(nanoseconds: 2_200_000_000)
      if statusToast == msg {
        statusToast = nil
      }
    }
  }

  // MARK: - Face ID
  func authenticateWithBiometrics() {
    let ctx = LAContext()
    var err: NSError?
    if ctx.canEvaluatePolicy(.deviceOwnerAuthentication, error: &err) {
      ctx.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Desbloquear Odiseo") { ok, _ in
        Task { @MainActor in
          if ok { self.isLocked = false }
        }
      }
    } else {
      isLocked = false
    }
  }

  // MARK: - Local Exact Reminders (no Apple Developer account required)
  private func requestNotificationPermission() {
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
  }

  func scheduleLocalReminderIfRequested(from text: String) {
    let lower = text.lowercased()
    guard lower.contains("recuérdame") || lower.contains("recuerdame") || lower.contains("avísame") || lower.contains("avisame") else {
      return
    }
    let pattern = try? NSRegularExpression(pattern: #"(\d+)\s*(min|minuto|minutos|hora|horas)"#, options: .caseInsensitive)
    let ns = lower as NSString
    if let match = pattern?.firstMatch(in: lower, range: NSRange(location: 0, length: ns.length)),
       let num = Double(ns.substring(with: match.range(at: 1))) {
      let unit = ns.substring(with: match.range(at: 2))
      let seconds = unit.hasPrefix("hora") ? num * 3600 : num * 60
      guard seconds >= 5 && seconds <= 86400 * 7 else { return }
      let content = UNMutableNotificationContent()
      content.title = "Odiseo · Recordatorio"
      content.body = text
      content.sound = .default
      let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
      let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)
      UNUserNotificationCenter.current().add(req)
      showToast("Alarma local agendada en iOS")
    }
  }

  // MARK: - COO (100% Groq)
  func sendCOOMessage(_ raw: String) {
    let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty, !isSendingCOO else { return }
    scheduleLocalReminderIfRequested(from: text)
    cooMessages.append(COOMessage(isUser: true, type: "text", text: text, rawCopy: "", audioURL: "", timestamp: nowHHMM()))
    isSendingCOO = true

    Task {
      defer { isSendingCOO = false }
      guard let url = URL(string: "\(serverURL)/api/app/coo") else { return }
      var req = URLRequest(url: url)
      req.httpMethod = "POST"
      req.setValue("application/json", forHTTPHeaderField: "Content-Type")
      req.timeoutInterval = 35
      let body: [String: Any] = ["message": text, "relay_telegram": relayToTelegram]
      req.httpBody = try? JSONSerialization.data(withJSONObject: body)

      do {
        let (data, _) = try await URLSession.shared.data(for: req)
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
          let reply = (json["reply"] as? String) ?? "Sin respuesta"
          let mtype = (json["type"] as? String) ?? "text"
          let rawCopy = (json["raw_copy"] as? String) ?? ""
          let audioPath = (json["audio_url"] as? String) ?? ""
          cooMessages.append(
            COOMessage(
              isUser: false,
              type: mtype,
              text: reply,
              rawCopy: rawCopy,
              audioURL: audioPath.isEmpty ? "" : "\(serverURL)\(audioPath)",
              timestamp: nowHHMM()
            )
          )
        }
      } catch {
        cooMessages.append(
          COOMessage(
            isUser: false,
            type: "text",
            text: "⚠️ No pude conectar con Odiseo (\(error.localizedDescription)). Verifica Tailscale.",
            rawCopy: "",
            audioURL: "",
            timestamp: nowHHMM()
          )
        )
      }
    }
  }

  // MARK: - Native Voice Note -> Groq Whisper
  func toggleVoiceRecording() {
    if isRecording {
      stopAndSendVoiceNote()
    } else {
      startVoiceRecording()
    }
  }

  private func startVoiceRecording() {
    let session = AVAudioSession.sharedInstance()
    do {
      try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
      try session.setActive(true)
      let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("odiseo_voice_\(Int(Date().timeIntervalSince1970)).m4a")
      let settings: [String: Any] = [
        AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
        AVSampleRateKey: 16000,
        AVNumberOfChannelsKey: 1,
        AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue,
      ]
      audioRecorder = try AVAudioRecorder(url: tmp, settings: settings)
      audioRecorder?.record()
      recordingURL = tmp
      isRecording = true
      showToast("Grabando nota de voz...")
    } catch {
      showToast("Error al iniciar micrófono")
    }
  }

  private func stopAndSendVoiceNote() {
    audioRecorder?.stop()
    audioRecorder = nil
    isRecording = false
    guard let fileURL = recordingURL, let bytes = try? Data(contentsOf: fileURL), !bytes.isEmpty else {
      return
    }
    try? FileManager.default.removeItem(at: fileURL)
    let b64 = bytes.base64EncodedString()
    cooMessages.append(COOMessage(isUser: true, type: "text", text: "Nota de voz enviada...", rawCopy: "", audioURL: "", timestamp: nowHHMM()))
    isSendingCOO = true

    Task {
      defer { isSendingCOO = false }
      guard let url = URL(string: "\(serverURL)/api/app/coo/audio") else { return }
      var req = URLRequest(url: url)
      req.httpMethod = "POST"
      req.setValue("application/json", forHTTPHeaderField: "Content-Type")
      req.timeoutInterval = 45
      let body: [String: Any] = ["audio_base64": b64, "relay_telegram": relayToTelegram]
      req.httpBody = try? JSONSerialization.data(withJSONObject: body)
      do {
        let (data, _) = try await URLSession.shared.data(for: req)
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
          let transcript = (json["transcript"] as? String) ?? ""
          if !transcript.isEmpty, let lastIdx = cooMessages.indices.last, cooMessages[lastIdx].isUser {
            cooMessages[lastIdx] = COOMessage(isUser: true, type: "text", text: "\"\(transcript)\"", rawCopy: "", audioURL: "", timestamp: nowHHMM())
          }
          let reply = (json["reply"] as? String) ?? "Listo."
          let mtype = (json["type"] as? String) ?? "text"
          let rawCopy = (json["raw_copy"] as? String) ?? ""
          cooMessages.append(COOMessage(isUser: false, type: mtype, text: reply, rawCopy: rawCopy, audioURL: "", timestamp: nowHHMM()))
        }
      } catch {
        cooMessages.append(COOMessage(isUser: false, type: "text", text: "⚠️ Error enviando nota de voz.", rawCopy: "", audioURL: "", timestamp: nowHHMM()))
      }
    }
  }

  // MARK: - Play J.A.R.V.I.S. Piper Voice
  func playVoiceMessage(_ msg: COOMessage) {
    if playingAudioId == msg.id {
      audioPlayer?.stop()
      playingAudioId = nil
      return
    }
    guard let url = URL(string: msg.audioURL) else { return }
    playingAudioId = msg.id
    Task {
      do {
        let (data, _) = try await URLSession.shared.data(from: url)
        try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try AVAudioSession.sharedInstance().setActive(true)
        let player = try AVAudioPlayer(data: data)
        self.audioPlayer = player
        player.play()
        let dur = max(1.0, player.duration)
        try? await Task.sleep(nanoseconds: UInt64((dur + 0.3) * 1_000_000_000))
        if self.playingAudioId == msg.id {
          self.playingAudioId = nil
        }
      } catch {
        self.playingAudioId = nil
      }
    }
  }

  // MARK: - Terminal (100% Antigravity)
  func sendTerminalPrompt(_ raw: String, target: String) {
    let prompt = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !prompt.isEmpty, !isSendingTerminal else { return }
    terminalMessages.append(
      TerminalMessage(isUser: true, target: target, tool: target, title: "", output: prompt, timestamp: nowHHMM())
    )
    isSendingTerminal = true

    Task {
      defer { isSendingTerminal = false }
      guard let url = URL(string: "\(serverURL)/api/app/terminal") else { return }
      var req = URLRequest(url: url)
      req.httpMethod = "POST"
      req.setValue("application/json", forHTTPHeaderField: "Content-Type")
      req.timeoutInterval = 120
      req.httpBody = try? JSONSerialization.data(withJSONObject: ["prompt": prompt, "target": target])
      do {
        let (data, _) = try await URLSession.shared.data(for: req)
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
          terminalMessages.append(
            TerminalMessage(
              isUser: false,
              target: target,
              tool: (json["tool"] as? String) ?? "antigravity",
              title: (json["title"] as? String) ?? "Salida",
              output: (json["output"] as? String) ?? "(sin salida)",
              timestamp: nowHHMM()
            )
          )
        }
      } catch {
        terminalMessages.append(
          TerminalMessage(
            isUser: false,
            target: target,
            tool: "error",
            title: "Error de conexión",
            output: error.localizedDescription,
            timestamp: nowHHMM()
          )
        )
      }
    }
  }

  // MARK: - Ecosystem Live Control
  func refreshEcosystem() {
    Task {
      guard let url = URL(string: "\(serverURL)/api/app/ecosystem") else { return }
      do {
        let (data, _) = try await URLSession.shared.data(from: url)
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        var st = EcosystemState()
        if let od = json["odiseo"] as? [String: Any] {
          st.usedGB = (od["used_gb"] as? Double) ?? 0
          st.totalGB = (od["total_gb"] as? Double) ?? 3.7
          st.ramPct = (od["ram_pct"] as? Int) ?? 0
          if let svcs = od["services"] as? [String: Bool] {
            st.botActive = svcs["odiseo-bot"] ?? false
            st.musicActive = svcs["odiseo-music"] ?? false
            st.memoryActive = svcs["odiseo-memory"] ?? false
          }
        }
        if let ry = json["ryzen"] as? [String: Any] {
          st.ryzenOnline = (ry["online"] as? Bool) ?? false
        }
        if let lt = json["light"] as? [String: Any] {
          st.lightOn = (lt["on"] as? Bool) ?? false
        }
        if let orf = json["orfeo"] as? [String: Any] {
          st.orfeoTitle = (orf["title"] as? String) ?? ""
          st.orfeoArtist = (orf["artist"] as? String) ?? ""
          st.orfeoPlaying = (orf["is_playing"] as? Bool) ?? false
        }
        self.ecosystem = st
      } catch {}
    }
  }

  func runEcosystemAction(_ action: String) {
    Task {
      guard let url = URL(string: "\(serverURL)/api/app/ecosystem/action") else { return }
      var req = URLRequest(url: url)
      req.httpMethod = "POST"
      req.setValue("application/json", forHTTPHeaderField: "Content-Type")
      req.httpBody = try? JSONSerialization.data(withJSONObject: ["action": action])
      if let (data, _) = try? await URLSession.shared.data(for: req),
         let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
         let msg = json["message"] as? String {
        showToast(msg)
      }
      refreshEcosystem()
    }
  }
}
