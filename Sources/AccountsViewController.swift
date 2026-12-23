import UIKit

final class AccountsViewController: UITableViewController {

    var onUpdate: (() -> Void)?

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Minhas Contas"
        view.backgroundColor = Theme.bgPrimary
        tableView.backgroundColor = Theme.bgPrimary
        tableView.separatorColor = Theme.border

        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Fechar", style: .plain, target: self, action: #selector(closeSelf))
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "+ Conta", style: .done, target: self, action: #selector(addAccount))
    }

    @objc private func closeSelf() {
        dismiss(animated: true, completion: nil)
    }

    @objc private func addAccount() {
        let vc = AccountFormViewController(existing: nil)
        vc.onSaved = { [weak self] in
            self?.tableView.reloadData()
            self?.onUpdate?()
        }
        navigationController?.pushViewController(vc, animated: true)
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return AppStore.shared.accounts.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "AccCell") ?? UITableViewCell(style: .subtitle, reuseIdentifier: "AccCell")
        let acc = AppStore.shared.accounts[indexPath.row]
        let isActive = (AppStore.shared.activeAccount?.id == acc.id)

        cell.backgroundColor = isActive ? Theme.bgCard : Theme.bgPrimary
        cell.textLabel?.text = acc.name
        cell.textLabel?.textColor = Theme.textPrimary
        cell.textLabel?.font = UIFont.systemFont(ofSize: 15, weight: isActive ? .bold : .regular)

        cell.detailTextLabel?.text = "\(acc.provider.displayName) • \(acc.model)"
        cell.detailTextLabel?.textColor = Theme.textSecondary
        cell.accessoryType = isActive ? .checkmark : .detailButton
        cell.tintColor = Theme.accent
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let acc = AppStore.shared.accounts[indexPath.row]
        AppStore.shared.activeAccountId = acc.id
        AppStore.shared.save()
        tableView.reloadData()
        onUpdate?()
    }

    override func tableView(_ tableView: UITableView, accessoryButtonTappedForRowWith indexPath: IndexPath) {
        let acc = AppStore.shared.accounts[indexPath.row]
        let vc = AccountFormViewController(existing: acc)
        vc.onSaved = { [weak self] in
            self?.tableView.reloadData()
            self?.onUpdate?()
        }
        navigationController?.pushViewController(vc, animated: true)
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let acc = AppStore.shared.accounts[indexPath.row]
            AppStore.shared.accounts.removeAll { $0.id == acc.id }
            if AppStore.shared.activeAccountId == acc.id {
                AppStore.shared.activeAccountId = AppStore.shared.accounts.first?.id
            }
            AppStore.shared.save()
            tableView.deleteRows(at: [indexPath], with: .automatic)
            onUpdate?()
        }
    }
}

final class AccountFormViewController: UIViewController {

    private let existing: AIAccount?
    var onSaved: (() -> Void)?

    private let scrollView = UIScrollView()
    private let stack = UIStackView()

    private let nameField = UITextField()
    private let providerControl = UISegmentedControl(items: ["Gemini", "OpenRouter", "OpenAI", "Groq", "Custom"])
    private let modelField = UITextField()
    private let apiKeyField = UITextField()
    private let customURLField = UITextField()
    private let customURLContainer = UIView()
    private let systemPromptField = UITextView()
    private let testBtn = UIButton(type: .system)
    private let statusLabel = UILabel()

    private let providers: [AIProvider] = [.gemini, .openrouter, .openai, .groq, .custom]

    init(existing: AIAccount?) {
        self.existing = existing
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = existing == nil ? "Nova Conta" : "Editar Conta"
        view.backgroundColor = Theme.bgPrimary

        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Salvar", style: .done, target: self, action: #selector(saveAccount))

        setupLayout()
        populateInitialValues()
    }

    private func setupLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.keyboardDismissMode = .interactive
        view.addSubview(scrollView)

        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 12
        scrollView.addSubview(stack)

        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: safe.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: safe.bottomAnchor),

            stack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -24)
        ])

        let hint = UILabel()
        hint.text = "Dica grátis: gere sua API Key do Google Gemini em aistudio.google.com/apikey (sem cartão) ou modelos grátis no openrouter.ai."
        hint.font = UIFont.systemFont(ofSize: 12)
        hint.textColor = Theme.textSecondary
        hint.numberOfLines = 0
        stack.addArrangedSubview(hint)

        addField(label: "Nome da conta", field: nameField, placeholder: "Ex: Meu Gemini")

        let provLbl = makeLabel("Provedor")
        stack.addArrangedSubview(provLbl)
        providerControl.tintColor = Theme.accent
        providerControl.addTarget(self, action: #selector(providerChanged), for: .valueChanged)
        stack.addArrangedSubview(providerControl)

        addField(label: "Modelo", field: modelField, placeholder: "gemini-2.5-flash")

        apiKeyField.isSecureTextEntry = true
        apiKeyField.autocapitalizationType = .none
        apiKeyField.autocorrectionType = .no
        addField(label: "API Key", field: apiKeyField, placeholder: "Cole sua chave aqui")

        // Custom URL container
        let urlStack = UIStackView()
        urlStack.axis = .vertical
        urlStack.spacing = 6
        urlStack.translatesAutoresizingMaskIntoConstraints = false
        customURLContainer.addSubview(urlStack)
        NSLayoutConstraint.activate([
            urlStack.topAnchor.constraint(equalTo: customURLContainer.topAnchor),
            urlStack.leadingAnchor.constraint(equalTo: customURLContainer.leadingAnchor),
            urlStack.trailingAnchor.constraint(equalTo: customURLContainer.trailingAnchor),
            urlStack.bottomAnchor.constraint(equalTo: customURLContainer.bottomAnchor)
        ])
        urlStack.addArrangedSubview(makeLabel("URL do Endpoint (OpenAI-compatible)"))
        styleTextField(customURLField, placeholder: "http://192.168.0.10:11434/v1/chat/completions")
        customURLField.autocapitalizationType = .none
        customURLField.autocorrectionType = .no
        urlStack.addArrangedSubview(customURLField)
        stack.addArrangedSubview(customURLContainer)

        stack.addArrangedSubview(makeLabel("System Prompt (opcional)"))
        systemPromptField.backgroundColor = Theme.bgInput
        systemPromptField.textColor = Theme.textPrimary
        systemPromptField.font = UIFont.systemFont(ofSize: 14)
        systemPromptField.layer.cornerRadius = 8
        systemPromptField.layer.borderWidth = 1
        systemPromptField.layer.borderColor = Theme.border.cgColor
        systemPromptField.heightAnchor.constraint(equalToConstant: 76).isActive = true
        stack.addArrangedSubview(systemPromptField)

        testBtn.setTitle("Testar Conexão", for: .normal)
        testBtn.setTitleColor(.white, for: .normal)
        testBtn.backgroundColor = Theme.bgCard
        testBtn.layer.cornerRadius = 10
        testBtn.layer.borderWidth = 1
        testBtn.layer.borderColor = Theme.border.cgColor
        testBtn.heightAnchor.constraint(equalToConstant: 42).isActive = true
        testBtn.addTarget(self, action: #selector(testConnection), for: .touchUpInside)
        stack.addArrangedSubview(testBtn)

        statusLabel.font = UIFont.systemFont(ofSize: 13)
        statusLabel.textColor = Theme.textSecondary
        statusLabel.numberOfLines = 0
        stack.addArrangedSubview(statusLabel)
    }

    private func makeLabel(_ text: String) -> UILabel {
        let lbl = UILabel()
        lbl.text = text
        lbl.font = UIFont.systemFont(ofSize: 12, weight: .semibold)
        lbl.textColor = Theme.textSecondary
        return lbl
    }

    private func styleTextField(_ field: UITextField, placeholder: String) {
        field.backgroundColor = Theme.bgInput
        field.textColor = Theme.textPrimary
        field.font = UIFont.systemFont(ofSize: 15)
        field.layer.cornerRadius = 8
        field.layer.borderWidth = 1
        field.layer.borderColor = Theme.border.cgColor
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 1))
        field.leftViewMode = .always
        field.attributedPlaceholder = NSAttributedString(string: placeholder, attributes: [.foregroundColor: Theme.textSecondary])
        field.heightAnchor.constraint(equalToConstant: 40).isActive = true
    }

    private func addField(label: String, field: UITextField, placeholder: String) {
        stack.addArrangedSubview(makeLabel(label))
        styleTextField(field, placeholder: placeholder)
        stack.addArrangedSubview(field)
    }

    private func populateInitialValues() {
        if let acc = existing {
            nameField.text = acc.name
            let idx = providers.firstIndex(of: acc.provider) ?? 0
            providerControl.selectedSegmentIndex = idx
            modelField.text = acc.model
            apiKeyField.text = acc.apiKey
            customURLField.text = acc.customURL ?? acc.provider.defaultBaseURL
            systemPromptField.text = acc.systemPrompt ?? ""
            customURLContainer.isHidden = (acc.provider != .custom)
        } else {
            providerControl.selectedSegmentIndex = 0
            modelField.text = AIProvider.gemini.defaultModel
            customURLField.text = AIProvider.custom.defaultBaseURL
            customURLContainer.isHidden = true
        }
    }

    @objc private func providerChanged() {
        let prov = providers[max(0, providerControl.selectedSegmentIndex)]
        modelField.text = prov.defaultModel
        customURLContainer.isHidden = (prov != .custom)
    }

    private func buildAccountFromForm() -> AIAccount? {
        let prov = providers[max(0, providerControl.selectedSegmentIndex)]
        let name = (nameField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let model = (modelField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let key = (apiKeyField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let url = (customURLField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let sys = systemPromptField.text.trimmingCharacters(in: .whitespacesAndNewlines)

        if prov != .custom && key.isEmpty {
            showAlert("Cole sua API Key primeiro.")
            return nil
        }
        if model.isEmpty {
            showAlert("Informe o nome do modelo.")
            return nil
        }

        return AIAccount(
            id: existing?.id ?? UUID().uuidString,
            name: name.isEmpty ? prov.displayName : name,
            provider: prov,
            model: model,
            apiKey: key,
            customURL: prov == .custom ? url : nil,
            systemPrompt: sys.isEmpty ? nil : sys
        )
    }

    @objc private func testConnection() {
        guard let acc = buildAccountFromForm() else { return }
        statusLabel.textColor = Theme.textSecondary
        statusLabel.text = "Testando conexão..."
        testBtn.isEnabled = false

        let ping = [ChatMessage(role: "user", text: "Responda apenas: OK")]
        AIClient.shared.send(account: acc, messages: ping) { [weak self] result in
            guard let self = self else { return }
            self.testBtn.isEnabled = true
            switch result {
            case .success(let reply):
                self.statusLabel.textColor = Theme.success
                self.statusLabel.text = "Conectado! Resposta: \(reply)"
            case .failure(let err):
                self.statusLabel.textColor = Theme.danger
                self.statusLabel.text = "Falha: \(err.localizedDescription)"
            }
        }
    }

    @objc private func saveAccount() {
        guard let acc = buildAccountFromForm() else { return }
        if let idx = AppStore.shared.accounts.firstIndex(where: { $0.id == acc.id }) {
            AppStore.shared.accounts[idx] = acc
        } else {
            AppStore.shared.accounts.append(acc)
        }
        AppStore.shared.activeAccountId = acc.id
        AppStore.shared.save()
        onSaved?()
        navigationController?.popViewController(animated: true)
    }

    private func showAlert(_ msg: String) {
        let a = UIAlertController(title: "Atenção", message: msg, preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
        present(a, animated: true, completion: nil)
    }
}
