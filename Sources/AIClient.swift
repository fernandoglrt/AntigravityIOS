import Foundation

final class AIClient {
    static let shared = AIClient()

    func send(account: AIAccount, messages: [ChatMessage], completion: @escaping (Result<String, Error>) -> Void) {
        if account.provider == .gemini {
            sendGemini(account: account, messages: messages, completion: completion)
        } else {
            sendOpenAICompatible(account: account, messages: messages, completion: completion)
        }
    }

    private func sendGemini(account: AIAccount, messages: [ChatMessage], completion: @escaping (Result<String, Error>) -> Void) {
        let encodedModel = account.model.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? account.model
        let encodedKey = account.apiKey.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? account.apiKey
        let urlString = "https://generativelanguage.googleapis.com/v1beta/models/\(encodedModel):generateContent?key=\(encodedKey)"

        guard let url = URL(string: urlString) else {
            completion(.failure(makeError("URL do Gemini inválida.")))
            return
        }

        var contents: [[String: Any]] = []
        for msg in messages where !msg.isError {
            var parts: [[String: Any]] = []
            if let imgFile = msg.imageFileName, let imgData = AppStore.shared.loadImageData(fileName: imgFile) {
                parts.append([
                    "inline_data": [
                        "mime_type": "image/jpeg",
                        "data": imgData.base64EncodedString()
                    ]
                ])
            }
            if !msg.text.isEmpty {
                parts.append(["text": msg.text])
            }
            contents.append([
                "role": msg.role == "assistant" ? "model" : "user",
                "parts": parts
            ])
        }

        var body: [String: Any] = ["contents": contents]
        if let sys = account.systemPrompt, !sys.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            body["system_instruction"] = [
                "parts": [["text": sys]]
            ]
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 60
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: body, options: [])

        URLSession.shared.dataTask(with: req) { data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    completion(.failure(error))
                    return
                }
                guard let data = data else {
                    completion(.failure(self.makeError("Resposta vazia do servidor.")))
                    return
                }
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                let json = (try? JSONSerialization.jsonObject(with: data, options: [])) as? [String: Any]

                if statusCode < 200 || statusCode >= 300 {
                    if let errDict = json?["error"] as? [String: Any], let msg = errDict["message"] as? String {
                        completion(.failure(self.makeError(msg)))
                    } else {
                        completion(.failure(self.makeError("Erro HTTP \(statusCode)")))
                    }
                    return
                }

                if let candidates = json?["candidates"] as? [[String: Any]],
                   let first = candidates.first,
                   let content = first["content"] as? [String: Any],
                   let parts = content["parts"] as? [[String: Any]] {
                    let reply = parts.compactMap { $0["text"] as? String }.joined()
                    completion(.success(reply.isEmpty ? "(resposta vazia)" : reply))
                } else {
                    completion(.failure(self.makeError("Não foi possível ler a resposta do Gemini.")))
                }
            }
        }.resume()
    }

    private func sendOpenAICompatible(account: AIAccount, messages: [ChatMessage], completion: @escaping (Result<String, Error>) -> Void) {
        let endpoint = (account.provider == .custom ? (account.customURL ?? "") : account.provider.defaultBaseURL)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let url = URL(string: endpoint) else {
            completion(.failure(makeError("URL do endpoint inválida.")))
            return
        }

        var apiMessages: [[String: Any]] = []
        if let sys = account.systemPrompt, !sys.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            apiMessages.append(["role": "system", "content": sys])
        }

        for msg in messages where !msg.isError {
            if let imgFile = msg.imageFileName, let imgData = AppStore.shared.loadImageData(fileName: imgFile) {
                let dataURI = "data:image/jpeg;base64," + imgData.base64EncodedString()
                apiMessages.append([
                    "role": msg.role,
                    "content": [
                        ["type": "text", "text": msg.text.isEmpty ? "Descreva esta imagem." : msg.text],
                        ["type": "image_url", "image_url": ["url": dataURI]]
                    ]
                ])
            } else {
                apiMessages.append(["role": msg.role, "content": msg.text])
            }
        }

        let body: [String: Any] = [
            "model": account.model,
            "messages": apiMessages
        ]

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 60
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !account.apiKey.isEmpty {
            req.setValue("Bearer \(account.apiKey)", forHTTPHeaderField: "Authorization")
        }
        if account.provider == .openrouter {
            req.setValue("https://antigravity.local", forHTTPHeaderField: "HTTP-Referer")
            req.setValue("Antigravity iOS 12", forHTTPHeaderField: "X-Title")
        }
        req.httpBody = try? JSONSerialization.data(withJSONObject: body, options: [])

        URLSession.shared.dataTask(with: req) { data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    completion(.failure(error))
                    return
                }
                guard let data = data else {
                    completion(.failure(self.makeError("Resposta vazia do servidor.")))
                    return
                }
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                let json = (try? JSONSerialization.jsonObject(with: data, options: [])) as? [String: Any]

                if statusCode < 200 || statusCode >= 300 {
                    if let errDict = json?["error"] as? [String: Any], let msg = errDict["message"] as? String {
                        completion(.failure(self.makeError(msg)))
                    } else {
                        completion(.failure(self.makeError("Erro HTTP \(statusCode)")))
                    }
                    return
                }

                if let choices = json?["choices"] as? [[String: Any]],
                   let first = choices.first,
                   let message = first["message"] as? [String: Any],
                   let content = message["content"] as? String {
                    completion(.success(content.isEmpty ? "(resposta vazia)" : content))
                } else {
                    completion(.failure(self.makeError("Não foi possível ler a resposta da API.")))
                }
            }
        }.resume()
    }

    private func makeError(_ text: String) -> NSError {
        return NSError(domain: "AntigravityAI", code: -1, userInfo: [NSLocalizedDescriptionKey: text])
    }
}
