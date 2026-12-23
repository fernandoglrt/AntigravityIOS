import Foundation

enum AIProvider: String, Codable, CaseIterable {
    case gemini = "gemini"
    case openrouter = "openrouter"
    case openai = "openai"
    case groq = "groq"
    case custom = "custom"

    var displayName: String {
        switch self {
        case .gemini: return "Google Gemini"
        case .openrouter: return "OpenRouter"
        case .openai: return "OpenAI (ChatGPT)"
        case .groq: return "Groq (Ultra Rápido)"
        case .custom: return "Endpoint Customizado"
        }
    }

    var defaultModel: String {
        switch self {
        case .gemini: return "gemini-2.5-flash"
        case .openrouter: return "google/gemini-2.0-flash-exp:free"
        case .openai: return "gpt-4o-mini"
        case .groq: return "llama-3.3-70b-versatile"
        case .custom: return "llama3"
        }
    }

    var defaultBaseURL: String {
        switch self {
        case .gemini: return "https://generativelanguage.googleapis.com"
        case .openrouter: return "https://openrouter.ai/api/v1/chat/completions"
        case .openai: return "https://api.openai.com/v1/chat/completions"
        case .groq: return "https://api.groq.com/openai/v1/chat/completions"
        case .custom: return "http://192.168.0.10:11434/v1/chat/completions"
        }
    }
}

struct AIAccount: Codable, Equatable {
    var id: String
    var name: String
    var provider: AIProvider
    var model: String
    var apiKey: String
    var customURL: String?
    var systemPrompt: String?
}

struct ChatMessage: Codable {
    var id: String
    var role: String // "user" or "assistant"
    var text: String
    var imageFileName: String?
    var isError: Bool
    var timestamp: Date

    init(role: String, text: String, imageFileName: String? = nil, isError: Bool = false) {
        self.id = UUID().uuidString
        self.role = role
        self.text = text
        self.imageFileName = imageFileName
        self.isError = isError
        self.timestamp = Date()
    }
}

struct ChatSession: Codable {
    var id: String
    var title: String
    var messages: [ChatMessage]
    var updatedAt: Date

    init(title: String = "Nova conversa") {
        self.id = UUID().uuidString
        self.title = title
        self.messages = []
        self.updatedAt = Date()
    }
}

struct AppStateData: Codable {
    var accounts: [AIAccount]
    var activeAccountId: String?
    var chats: [ChatSession]
    var activeChatId: String?
}

final class AppStore {
    static let shared = AppStore()

    private let fileURL: URL
    private let imagesDir: URL

    var accounts: [AIAccount] = []
    var activeAccountId: String?
    var chats: [ChatSession] = []
    var activeChatId: String?

    private init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.fileURL = docs.appendingPathComponent("antigravity_store_v1.json")
        self.imagesDir = docs.appendingPathComponent("images", isDirectory: true)
        try? FileManager.default.createDirectory(at: imagesDir, withIntermediateDirectories: true, attributes: nil)
        load()
    }

    var activeAccount: AIAccount? {
        if let id = activeAccountId, let found = accounts.first(where: { $0.id == id }) {
            return found
        }
        return accounts.first
    }

    var activeChatIndex: Int? {
        if let id = activeChatId, let idx = chats.firstIndex(where: { $0.id == id }) {
            return idx
        }
        return nil
    }

    var activeChat: ChatSession? {
        guard let idx = activeChatIndex else { return nil }
        return chats[idx]
    }

    func ensureActiveChat() -> Int {
        if let idx = activeChatIndex {
            return idx
        }
        let session = ChatSession()
        chats.insert(session, at: 0)
        activeChatId = session.id
        save()
        return 0
    }

    func createNewChat() -> ChatSession {
        let session = ChatSession()
        chats.insert(session, at: 0)
        activeChatId = session.id
        save()
        return session
    }

    func deleteChat(id: String) {
        if let chat = chats.first(where: { $0.id == id }) {
            for msg in chat.messages {
                if let file = msg.imageFileName {
                    try? FileManager.default.removeItem(at: imagesDir.appendingPathComponent(file))
                }
            }
        }
        chats.removeAll { $0.id == id }
        if activeChatId == id {
            activeChatId = chats.first?.id
        }
        save()
    }

    func saveImageData(_ data: Data) -> String? {
        let name = UUID().uuidString + ".jpg"
        let url = imagesDir.appendingPathComponent(name)
        do {
            try data.write(to: url)
            return name
        } catch {
            return nil
        }
    }

    func loadImageData(fileName: String) -> Data? {
        let url = imagesDir.appendingPathComponent(fileName)
        return try? Data(contentsOf: url)
    }

    func save() {
        let dataObj = AppStateData(
            accounts: accounts,
            activeAccountId: activeAccountId,
            chats: chats,
            activeChatId: activeChatId
        )
        if let encoded = try? JSONEncoder().encode(dataObj) {
            try? encoded.write(to: fileURL, options: .atomic)
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode(AppStateData.self, from: data) else {
            return
        }
        self.accounts = decoded.accounts
        self.activeAccountId = decoded.activeAccountId
        self.chats = decoded.chats
        self.activeChatId = decoded.activeChatId
    }
}
