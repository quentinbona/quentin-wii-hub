import AppKit
import SwiftUI
import UniformTypeIdentifiers

let root = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("WiiMods")
// Native equivalents of the light theme in qb-design-system/src/tokens.css.
extension Color {
  init(qb value: Int) {
    self.init(
      .sRGB, red: Double(value >> 16) / 255, green: Double(value >> 8 & 255) / 255,
      blue: Double(value & 255) / 255)
  }
}
let paper = Color(qb: 0xf3f0e8)
let surface = Color(qb: 0xfaf8f2)
let insetPaper = Color(qb: 0xede9df)
let ruleColor = Color(qb: 0xcbc5b8)
let wine = Color(qb: 0x7a3045)
let ink = Color(qb: 0x17233c)
let muted = Color(qb: 0x626879)
let good = Color(qb: 0x42644c)
func display(_ size: CGFloat) -> Font {
  .custom(NSFont(name: "Newsreader", size: size) == nil ? "Georgia" : "Newsreader", size: size)
}
func ui(_ size: CGFloat) -> Font {
  .custom(
    NSFont(name: "SpaceGrotesk-Regular", size: size) == nil ? "Arial" : "SpaceGrotesk-Regular",
    size: size)
}
let meta = Font.system(size: 11, weight: .medium, design: .monospaced)
let settings =
  (try? JSONDecoder().decode(
    [String: String].self, from: Data(contentsOf: root.appendingPathComponent("settings.json"))))
  ?? [:]
let consoleAddress = settings["wii"] ?? "Unconfigured"
let hostAddress = settings["mac"] ?? "Unconfigured"
struct Item: Identifiable {
  let id: String, title: String, note: String, icon: String
  init(_ id: String, _ title: String, _ note: String, _ icon: String) {
    self.id = id
    self.title = title
    self.note = note
    self.icon = icon
  }
}
let items = [
  Item("WiiPhysics", "WiiPhysics", "Physics sandbox · 1.8 MB", "cube.transparent.fill"),
  Item("WiiSPACE", "WiiSPACE", "Co-op space shooter · 1.6 MB", "sparkles"),
  Item("WiiX-Ball", "WiiX-Ball", "Brick breaker · 5.9 MB", "square.grid.3x2.fill"),
  Item("VC_Test", "Controller Test", "Buttons and inputs · 2 MB", "gamecontroller.fill"),
  Item("240pSuite", "240p Test Suite", "TV calibration · 1.8 MB", "tv"),
]
func helper(_ args: [String]) -> Process {
  let p = Process()
  p.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/python3")
  p.currentDirectoryURL = root
  p.arguments = ["-B", "-u", Bundle.main.url(forResource: "hub", withExtension: "py")!.path] + args
  return p
}
final class Model: ObservableObject {
  @Published var server = "Checking"
  @Published var busy = false
  @Published var message = "Open the Homebrew Channel and wait for its network icon to light up."
  @Published var error = false
  @Published var percent: Int?
  @Published var history = [String]()
  @Published var log = ""
  @Published var selection = "All"
  var process: Process?
  var checking = false
  func refresh() {
    if checking { return }
    checking = true
    DispatchQueue.global().async {
      let p = helper(["status"])
      let pipe = Pipe()
      p.standardOutput = pipe
      var state = "Unavailable"
      do {
        try p.run()
        let out = pipe.fileHandleForReading.readDataToEndOfFile()
        let s = String(decoding: out, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        if ["Off", "Port busy", "Listening", "Connected"].contains(s) { state = s }
      } catch {}
      var tail = ""
      if let f = try? FileHandle(forReadingFrom: root.appendingPathComponent("riifs.log")) {
        defer { try? f.close() }
        let n = (try? f.seekToEnd()) ?? 0
        try? f.seek(toOffset: n > 18000 ? n - 18000 : 0)
        tail = String(decoding: (try? f.read(upToCount: 18000)) ?? Data(), as: UTF8.self)
      }
      let result = (state, tail)
      DispatchQueue.main.async {
        self.server = result.0
        self.log = result.1
        self.checking = false
      }
    }
  }
  func line(_ s: String) {
    if s.hasPrefix("PROGRESS ") {
      percent = Int(s.dropFirst(9))
      message =
        percent == 100 ? "Upload sent." : "Sending to Wii · " + (percent ?? 0).description + "%"
    } else {
      error = s.hasPrefix("ERROR ")
      message = error ? String(s.dropFirst(6)) : s
      history.append(Date().formatted(date: .omitted, time: .standard) + "  " + message)
      if history.count > 90 { history.removeFirst() }
    }
  }
  func run(_ args: [String], _ title: String) {
    guard !busy else { return }
    busy = true
    percent = nil
    line(title)
    let p = helper(args)
    let pipe = Pipe()
    process = p
    p.standardOutput = pipe
    p.standardError = pipe
    do { try p.run() } catch {
      self.line("ERROR " + error.localizedDescription)
      busy = false
      process = nil
      return
    }
    DispatchQueue.global().async {
      var buffer = Data()
      while true {
        let data = pipe.fileHandleForReading.availableData
        if data.isEmpty { break }
        buffer.append(data)
        while let i = buffer.firstIndex(of: 10) {
          let s = String(decoding: buffer[..<i], as: UTF8.self)
          buffer.removeSubrange(...i)
          DispatchQueue.main.async { self.line(s) }
        }
      }
      p.waitUntilExit()
      DispatchQueue.main.async {
        if p.terminationStatus != 0 && !self.error {
          self.line("ERROR Operation stopped. See Activity for details.")
        }
        self.process = nil
        self.busy = false
        self.percent = nil
        self.refresh()
      }
    }
  }
  func local() {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = ["dol", "elf"].compactMap { UTType(filenameExtension: $0) }
    panel.message = "Choose a trusted standalone Wii executable. It will run on your Wii."
    panel.prompt = "Send to Wii"
    if panel.runModal() == .OK, let url = panel.url {
      run(["launch", url.path], url.lastPathComponent)
    }
  }
}
struct Remote: View {
  var body: some View {
    ZStack {
      RoundedRectangle(cornerRadius: 17).fill(surface).overlay(
        RoundedRectangle(cornerRadius: 17).stroke(ink, lineWidth: 1.5))
      VStack(spacing: 6) {
        HStack {
          Circle().fill(wine).frame(width: 6, height: 6)
          Spacer()
        }.padding(.horizontal, 8)
        Image(systemName: "plus").font(.system(size: 23, weight: .black))
        Circle().fill(.white).frame(width: 21, height: 21).shadow(radius: 1).overlay(
          Text("A").font(.system(size: 11, weight: .bold)))
        HStack(spacing: 4) {
          ForEach(0..<3, id: \.self) { _ in Circle().fill(.white).frame(width: 7, height: 7) }
        }
        Image(systemName: "circle.grid.3x3.fill").font(.system(size: 10))
        ForEach(["1", "2"], id: \.self) { s in
          Circle().fill(.white).frame(width: 14, height: 14).overlay(Text(s).font(.system(size: 9)))
        }
        HStack(spacing: 4) {
          ForEach(0..<4, id: \.self) { i in
            Rectangle().fill(i == 0 ? wine : .gray.opacity(0.45)).frame(width: 4, height: 4)
          }
        }
      }.foregroundColor(ink)
    }.frame(width: 49, height: 176).shadow(color: ink.opacity(0.12), radius: 0, x: 5, y: 6)
      .rotationEffect(.degrees(24))
  }
}
struct Hub: View {
  @StateObject var m = Model()
  @State var activity = false
  @State var confirm = false
  @State var pending: Item?
  let ticker = Timer.publish(every: 3, on: .main, in: .common).autoconnect()
  var active: Bool { ["Connected", "Listening"].contains(m.server) }
  func cached(_ item: Item) -> Bool {
    FileManager.default.fileExists(
      atPath: root.appendingPathComponent("Hub Library/" + item.id + "/boot.dol").path)
  }
  func tile(_ item: Item) -> some View {
    let local = item.id == "local"
    return Button {
      if local {
        m.local()
      } else if cached(item) {
        m.run(["launch", item.id], item.title)
      } else {
        pending = item
      }
    } label: {
      HStack(spacing: 12) {
        Image(systemName: item.icon).font(.system(size: 20, weight: .medium)).foregroundColor(wine)
          .frame(width: 43, height: 43).background(insetPaper, in: RoundedRectangle(cornerRadius: 3))
        VStack(alignment: .leading, spacing: 4) {
          Text(item.title).font(ui(16).bold())
          Text(item.note).font(ui(13)).foregroundColor(muted)
        }
        Spacer()
        Image(systemName: local ? "plus" : cached(item) ? "play.fill" : "arrow.down.circle").font(
          .system(size: 16)
        ).foregroundColor(muted)
      }.padding(14).background(surface).overlay(Rectangle().strokeBorder(ruleColor)).contentShape(
        Rectangle())
    }.buttonStyle(.plain).accessibilityHint(
      local ? "Choose a local file" : cached(item) ? "Send to Wii" : "Download and send to Wii"
    ).disabled(m.busy)
  }
  var hero: some View {
    ZStack(alignment: .leading) {
      HStack {
        Spacer()
        ZStack {
          ForEach(1..<5, id: \.self) { i in
            Circle().stroke(wine.opacity(0.22), lineWidth: 1).frame(
              width: CGFloat(i) * 62, height: CGFloat(i) * 62)
          }
          Remote().scaleEffect(0.85)
        }.frame(width: 208, height: 168)
      }
      VStack(alignment: .leading, spacing: 6) {
        Text("01   /   DISC MOD     •     XF").font(meta).tracking(1).foregroundColor(wine)
        Text("Storm Island").font(display(37))
        Text("Wii Sports Resort   /   Select NTSC Disc Audio if available.").font(ui(14))
          .foregroundColor(muted)
        Button {
          m.run(["launch", "storm"], "Starting Storm Island…")
        } label: {
          Label("Launch Riivolution", systemImage: "play.fill").font(ui(14).bold()).foregroundColor(
            .white
          ).padding(.horizontal, 16).padding(.vertical, 10).background(wine)
        }.buttonStyle(.plain).padding(.top, 6).disabled(m.busy)
      }.padding(.leading, 24)
    }.frame(height: 168).background(surface).clipped().overlay(Rectangle().strokeBorder(ruleColor))
  }
  var body: some View {
    VStack(spacing: 16) {
      HStack(spacing: 12) {
        Text("QB").font(display(19)).foregroundColor(surface).frame(width: 44, height: 44)
          .background(wine)
        Text("Wii Hub").font(display(33))
        Spacer()
        Text("WII  /  " + consoleAddress).font(meta).foregroundColor(muted)
        Button {
          activity = true
        } label: {
          Label("Activity", systemImage: "waveform.path.ecg")
        }.buttonStyle(.bordered)
      }
      hero
      HStack {
        Image(systemName: active ? "antenna.radiowaves.left.and.right" : "circle.dotted")
          .foregroundColor(active ? good : muted)
        Text("RiiFS  ·  " + m.server).font(ui(14).bold())
        Text("READ ONLY   /   " + hostAddress + ":1137").foregroundColor(muted).font(meta)
        Spacer()
        Button(active ? "Stop server" : "Start server") {
          if active { confirm = true } else { m.run(["start"], "Starting server…") }
        }.disabled(m.busy || !["Off", "Listening", "Connected"].contains(m.server))
      }.padding(.horizontal, 4)
      Rectangle().fill(ruleColor).frame(height: 1)
      HStack {
        Text("02").font(meta).foregroundColor(wine)
        Text("Homebrew").font(display(25))
        Spacer()
        Picker("Show", selection: $m.selection) {
          ForEach(["All", "Games", "Utilities"], id: \.self) { Text($0) }
        }.labelsHidden().pickerStyle(.segmented).frame(width: 220)
      }
      LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible())], spacing: 12) {
        ForEach(
          items.filter {
            m.selection == "All"
              || (m.selection == "Games"
                ? items.prefix(3).map(\.id).contains($0.id)
                : items.suffix(2).map(\.id).contains($0.id))
          }
        ) { tile($0) }
        tile(Item("local", "Send a file", "Choose a .dol or .elf", "folder"))
      }
      Spacer(minLength: 0)
      HStack(spacing: 10) {
        if m.busy {
          ProgressView().controlSize(.small)
        } else {
          Image(systemName: m.error ? "exclamationmark.triangle.fill" : "info.circle")
            .foregroundColor(wine)
        }
        Text(m.message).font(ui(14)).foregroundColor(m.error ? wine : ink).textSelection(.enabled)
          .fixedSize(horizontal: false, vertical: true)
        Spacer()
        if m.busy { Button("Cancel") { m.process?.terminate() } }
      }.frame(minHeight: 32).padding(.horizontal, 14).padding(.vertical, 8).background(insetPaper)
        .overlay(alignment: .bottom) {
          if let n = m.percent { ProgressView(value: Double(n), total: 100).tint(wine) }
        }
    }.padding(24).frame(minWidth: 735, minHeight: 708).background(paper.ignoresSafeArea())
      .foregroundColor(ink).font(ui(14)).tint(wine).preferredColorScheme(.light)
      .onAppear { m.refresh() }.onReceive(ticker) { _ in m.refresh() }
      .alert("Stop the Storm Island server?", isPresented: $confirm) {
        Button("Stop server", role: .destructive) { m.run(["stop"], "Stopping RiiFS…") }
        Button("Cancel", role: .cancel) {}
      } message: {
        Text(
          "Exit the game first. Stopping RiiFS interrupts active games, including sessions started from Terminal."
        )
      }
      .alert(
        "Download and send to Wii?",
        isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
        presenting: pending
      ) { item in
        Button("Download and send") { m.run(["launch", item.id], item.title) }
        Button("Cancel", role: .cancel) {}
      } message: { item in
        Text(
          item.title
            + " will be saved on this Mac from Open Shop Channel and checked against its published checksum. Open Homebrew Channel first. Some apps may still need storage for features or saves."
        )
      }
      .sheet(isPresented: $activity) {
        VStack(alignment: .leading, spacing: 14) {
          HStack {
            Text("Activity").font(display(26))
            Spacer()
            Button("Done") { activity = false }.keyboardShortcut(.defaultAction)
          }
          Text("Uploads").foregroundColor(wine)
          ScrollView {
            Text(
              m.history.reversed().joined(separator: "\n").isEmpty
                ? "No uploads this session." : m.history.reversed().joined(separator: "\n")
            ).frame(maxWidth: .infinity, alignment: .leading)
          }.frame(height: 120)
          Text("RiiFS  ·  newest first").foregroundColor(wine)
          ScrollView {
            Text(m.log.split(separator: "\n").reversed().prefix(75).joined(separator: "\n")).frame(
              maxWidth: .infinity, alignment: .leading)
          }
          Text(
            "RiiFS keeps running after you close Wii Hub. Stop it here after playing to let your Mac sleep."
          ).foregroundColor(muted)
          Button("Show WiiMods in Finder") { NSWorkspace.shared.open(root) }
        }.textSelection(.enabled).font(.system(size: 12, design: .monospaced)).padding(22).frame(
          width: 680, height: 540
        ).background(paper).foregroundColor(ink)
      }
  }
}
@main struct WiiHub: App {
  var body: some Scene {
    Window("Wii Hub", id: "main") { Hub() }.defaultSize(width: 770, height: 738).windowResizability(
      .contentMinSize)
  }
}
