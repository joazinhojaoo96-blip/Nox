import SwiftUI
import UniformTypeIdentifiers

@main
struct NoxApp: App {
    var body: some Scene {
        WindowGroup { Home().preferredColorScheme(.dark) }
    }
}

private let mint = Color(red: 0.29, green: 1, blue: 0.76)
private let maxBytes = 2_000_000
private let catalogURL = URL(string: "https://raw.githubusercontent.com/joazinhojaoo96-blip/Nox/main/catalog.json")!

struct NoxError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

struct UserScript: Codable, Identifiable {
    var id = UUID()
    let name: String
    let code: String
    let source: String
    let matches: [String]

    init(data: Data, source: String) throws {
        guard data.count <= maxBytes, let code = String(data: data, encoding: .utf8),
              code.utf16.count <= 500_000 else {
            throw NoxError("O arquivo precisa ser UTF-8 e ter até 500 mil caracteres.")
        }
        let lines = code.components(separatedBy: .newlines)
        guard let start = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "// ==UserScript==" }),
              let end = lines.indices.dropFirst(start + 1).first(where: { lines[$0].trimmingCharacters(in: .whitespaces) == "// ==/UserScript==" }) else {
            throw NoxError("Não foi encontrado um cabeçalho de userscript válido. O link precisa retornar JavaScript, não uma página HTML.")
        }
        var tags: [String: [String]] = [:]
        for line in lines[(start + 1)..<end] {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("//") else { continue }
            let value = trimmed.dropFirst(2).trimmingCharacters(in: .whitespaces)
            guard value.hasPrefix("@") else { continue }
            let parts = value.dropFirst().split(maxSplits: 1, whereSeparator: { $0.isWhitespace })
            guard let key = parts.first else { continue }
            tags[String(key), default: []].append(parts.count == 2 ? String(parts[1]).trimmingCharacters(in: .whitespaces) : "")
        }
        guard let name = tags["name"]?.first, !name.isEmpty,
              let matches = tags["match"], !matches.isEmpty,
              matches.allSatisfy({ !$0.isEmpty }) else {
            throw NoxError("O cabeçalho precisa informar @name e @match.")
        }
        let allowed = Set(["name","match","exclude-match","exclude","description","grant","version","author","namespace","license","noframes","run-at","icon","homepage","homepageURL","updateURL","downloadURL","supportURL"])
        guard tags.keys.allSatisfy({ allowed.contains($0) }),
              (tags["grant"] ?? []).allSatisfy({ $0 == "none" }),
              (tags["run-at"] ?? []).allSatisfy({ $0 == "document-end" }) else {
            throw NoxError("Este script usa diretivas ou permissões que a extensão Nox ainda não suporta.")
        }
        let rules = matches + (tags["exclude"] ?? []) + (tags["exclude-match"] ?? [])
        guard rules.allSatisfy({ $0.range(of: #"^(\*|https?)://(\*|(?:\*\.)?[a-z0-9.-]+)(/\S*)$"#, options: [.regularExpression, .caseInsensitive]) != nil }) else {
            throw NoxError("Uma regra de endereço não é suportada pelo Nox.")
        }
        self.name = name
        self.code = code
        self.source = source
        self.matches = matches
    }
}

struct CatalogEntry: Codable, Identifiable {
    let id: String
    let name: String
    let description: String
    let author: String
    let url: URL
}

final class HTTPSOnly: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(request.url?.scheme?.lowercased() == "https" ? request : nil)
    }
}

enum Fetcher {
    static func get(_ url: URL, limit: Int = maxBytes) async throws -> Data {
        guard url.scheme?.lowercased() == "https", url.host != nil,
              url.user == nil, url.password == nil else {
            throw NoxError("Informe uma URL HTTPS válida.")
        }
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        let session = URLSession(configuration: config, delegate: HTTPSOnly(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        let (bytes, response) = try await session.bytes(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
              http.url?.scheme == "https" else {
            throw NoxError("O servidor não retornou um arquivo válido.")
        }
        guard response.expectedContentLength <= Int64(limit) else { throw NoxError("Arquivo muito grande.") }
        var data = Data()
        for try await byte in bytes {
            guard data.count < limit else { throw NoxError("Arquivo muito grande.") }
            data.append(byte)
        }
        return data
    }
}

@MainActor
final class ScriptStore: ObservableObject {
    @Published private(set) var scripts: [UserScript] = []
    @Published var message = ""
    private let location = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Nox", isDirectory: true).appendingPathComponent("library.json")

    init() {
        do {
            if FileManager.default.fileExists(atPath: location.path) {
                scripts = try JSONDecoder().decode([UserScript].self, from: Data(contentsOf: location))
            }
        } catch { message = "Não foi possível abrir a biblioteca: " + error.localizedDescription }
    }

    private func persist(_ next: [UserScript]) throws {
        try FileManager.default.createDirectory(at: location.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(next).write(to: location, options: .atomic)
        scripts = next
    }

    func add(_ script: UserScript) throws {
        guard !scripts.contains(where: { $0.code == script.code }) else { throw NoxError("Este script já está na biblioteca.") }
        try persist([script] + scripts)
    }

    func remove(_ script: UserScript) throws {
        try persist(scripts.filter { $0.id != script.id })
    }
}

struct ScriptDocument: FileDocument {
    static var readableContentTypes: [UTType] { [UTType(filenameExtension: "js") ?? .plainText] }
    let code: String
    init(code: String) { self.code = code }
    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents, let code = String(data: data, encoding: .utf8) else { throw NoxError("Arquivo inválido.") }
        self.code = code
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(code.utf8))
    }
}

@MainActor
struct Home: View {
    @StateObject private var store = ScriptStore()
    @State private var urlText = ""
    @State private var busy = false
    @State private var importing = false
    @State private var review: UserScript?
    @State private var selected: UserScript?
    @State private var catalog: [CatalogEntry] = []
    @State private var catalogLoading = false
    @State private var catalogError = ""
    @State private var query = ""
    @State private var exportDocument = ScriptDocument(code: "")
    @State private var exporting = false
    @State private var exportName = "Nox.user.js"
    @State private var tab = 0
    @State private var error = ""
    @State private var sheetError = ""

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                List {
                    Section {
                        HStack(spacing: 14) {
                            Image("logo").resizable().frame(width: 56, height: 56).clipShape(RoundedRectangle(cornerRadius: 13))
                            VStack(alignment: .leading) {
                                Text("Nox").font(.title.bold())
                                Text("Userscripts para Safari").foregroundStyle(mint)
                            }
                        }
                    }
                    Section("Baixar URL") {
                        TextField("https://…/script.user.js", text: $urlText)
                            .keyboardType(.URL).textContentType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                        Button {
                            download(urlText)
                        } label: {
                            if busy { ProgressView() } else { Label("Baixar URL", systemImage: "arrow.down.circle.fill") }
                        }.disabled(busy || urlText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        Text("Aceita links HTTPS diretos e redirecionamentos HTTPS para arquivos de userscript.").font(.footnote).foregroundStyle(.secondary)
                    }
                    Section("Arquivos") {
                        Button { importing = true } label: { Label("Importar Userscript", systemImage: "folder") }.disabled(busy)
                    }
                    Section("Safari") {
                        Text("Revise e salve o script. Para instalar, exporte-o para Arquivos e importe pelo painel da extensão Nox no Safari. A extensão precisa estar autorizada nos Ajustes.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }.navigationTitle("Baixador")
            }.tabItem { Label("Baixador", systemImage: "arrow.down.circle") }.tag(0)

            NavigationStack {
                List {
                    Section("Minha biblioteca") {
                        if store.scripts.isEmpty { Text("Nenhum userscript salvo.").foregroundStyle(.secondary) }
                        ForEach(store.scripts) { script in
                            Button { selected = script } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(script.name).foregroundStyle(.primary)
                                    Text(script.matches.joined(separator: ", ")).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                                }
                            }.swipeActions {
                                Button(role: .destructive) { do { try store.remove(script) } catch { self.error = error.localizedDescription } } label: { Label("Excluir", systemImage: "trash") }
                            }
                        }
                    }
                    Section("Descobrir userscripts") {
                        if catalogLoading { ProgressView("Carregando catálogo…") }
                        if !catalogError.isEmpty { Text(catalogError).foregroundStyle(.secondary) }
                        let filtered = catalog.filter { query.isEmpty || ($0.name + " " + $0.description).localizedCaseInsensitiveContains(query) }
                        ForEach(filtered) { item in
                            Button { download(item.url.absoluteString) } label: {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(item.name).font(.headline).foregroundStyle(.primary)
                                    Text(item.description).font(.subheadline).foregroundStyle(.secondary)
                                    Text(item.author).font(.caption).foregroundStyle(mint)
                                }
                            }.disabled(busy)
                        }
                        Button { Task { await refreshCatalog() } } label: { Label("Atualizar catálogo", systemImage: "arrow.clockwise") }.disabled(catalogLoading)
                    }
                }.navigationTitle("Userscripts")
                    .searchable(text: $query, prompt: "Buscar no catálogo")
                    .task { if catalog.isEmpty { await refreshCatalog() } }
            }.tabItem { Label("Userscripts", systemImage: "scroll") }.tag(1)
        }
        .tint(mint)
        .fileImporter(isPresented: $importing, allowedContentTypes: [UTType(filenameExtension: "js") ?? .plainText, .plainText, .data]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                guard url.pathExtension.lowercased() == "js" else { throw NoxError("Selecione um arquivo .js.") }
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size <= maxBytes else { throw NoxError("Arquivo muito grande.") }
                review = try UserScript(data: Data(contentsOf: url), source: url.lastPathComponent)
            } catch { self.error = error.localizedDescription }
        }
        .sheet(item: $review) { script in
            detail(script, isNew: true)
        }
        .sheet(item: $selected) { script in
            detail(script, isNew: false)
        }
        .alert("Nox", isPresented: Binding(get: { !error.isEmpty || !store.message.isEmpty }, set: { if !$0 { error = ""; store.message = "" } })) {
            Button("OK") { error = ""; store.message = "" }
        } message: { Text(error.isEmpty ? store.message : error) }
    }

    private func detail(_ script: UserScript, isNew: Bool) -> some View {
        NavigationStack {
            List {
                Section("Origem") { Text(script.source).textSelection(.enabled) }
                Section("Sites permitidos pelo script") { ForEach(Array(script.matches.enumerated()), id: \.offset) { _, rule in Text(rule).font(.system(.footnote, design: .monospaced)) } }
                Section("Código") { Text(script.code).font(.system(.caption, design: .monospaced)).textSelection(.enabled) }
                Section {
                    Text("Scripts podem ler e alterar dados dos sites indicados. Confira o código antes de usar. Salvar não executa o script.").font(.footnote)
                    if isNew {
                        Button { do { try store.add(script); review = nil; tab = 1 } catch { sheetError = error.localizedDescription } } label: { Label("Salvar na biblioteca", systemImage: "tray.and.arrow.down") }
                    } else {
                        Button {
                            exportDocument = ScriptDocument(code: script.code)
                            exportName = script.name.replacingOccurrences(of: "/", with: "-") + ".user.js"
                            exporting = true
                        } label: { Label("Exportar para Arquivos", systemImage: "square.and.arrow.up") }
                    }
                }
            }.navigationTitle(script.name)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fechar") { review = nil; selected = nil } } }
                .fileExporter(isPresented: $exporting, document: exportDocument, contentType: UTType(filenameExtension: "js") ?? .plainText, defaultFilename: exportName) { result in
                    if case .failure(let failure) = result { sheetError = failure.localizedDescription }
                }
                .alert("Nox", isPresented: Binding(get: { !sheetError.isEmpty }, set: { if !$0 { sheetError = "" } })) {
                    Button("OK") { sheetError = "" }
                } message: { Text(sheetError) }
        }
    }

    private func download(_ raw: String) {
        guard !busy else { return }
        guard let url = URL(string: raw.trimmingCharacters(in: .whitespacesAndNewlines)) else { error = "URL inválida."; return }
        busy = true
        Task {
            defer { busy = false }
            do { let data = try await Fetcher.get(url); review = try UserScript(data: data, source: url.absoluteString) }
            catch { self.error = error.localizedDescription }
        }
    }

    private func refreshCatalog() async {
        guard !catalogLoading else { return }
        catalogLoading = true
        defer { catalogLoading = false }
        do {
            let data = try await Fetcher.get(catalogURL, limit: 100_000)
            catalog = try JSONDecoder().decode([CatalogEntry].self, from: data)
            catalogError = ""
        } catch {
            catalogError = "Não foi possível carregar o catálogo. Tente novamente."
        }
    }
}
