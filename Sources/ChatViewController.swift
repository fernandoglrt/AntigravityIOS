import UIKit

final class ChatViewController: UIViewController {

    private let tableView = UITableView(frame: .zero, style: .plain)
    private let emptyView = UIView()
    private let emptyTitleLabel = UILabel()
    private let emptyDescLabel = UILabel()
    private let emptyActionBtn = UIButton(type: .system)

    private let attachBar = UIView()
    private let attachThumb = UIImageView()
    private let attachLabel = UILabel()
    private let attachRemoveBtn = UIButton(type: .system)
    private var attachBarHeightConstraint: NSLayoutConstraint!

    private let composerView = UIView()
    private let attachBtn = UIButton(type: .system)
    private let inputTextView = UITextView()
    private let sendBtn = UIButton(type: .system)
    private var composerBottomConstraint: NSLayoutConstraint!
    private var inputHeightConstraint: NSLayoutConstraint!

    private var pendingImageData: Data?
    private var isSending = false

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.bgPrimary
        setupNavBar()
        setupViews()
        setupKeyboardObservers()
        refreshUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshUI()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    private func setupNavBar() {
        let chatsBtn = UIBarButtonItem(title: "Chats", style: .plain, target: self, action: #selector(openChats))
        navigationItem.leftBarButtonItem = chatsBtn

        let accountsBtn = UIBarButtonItem(title: "Contas", style: .plain, target: self, action: #selector(openAccounts))
        let newBtn = UIBarButtonItem(title: "+ Novo", style: .plain, target: self, action: #selector(startNewChat))
        navigationItem.rightBarButtonItems = [accountsBtn, newBtn]
    }

    private func updateTitleView() {
        let container = UIView(frame: CGRect(x: 0, y: 0, width: 180, height: 36))

        let titleLbl = UILabel(frame: CGRect(x: 0, y: 2, width: 180, height: 18))
        titleLbl.text = "Antigravity"
        titleLbl.textAlignment = .center
        titleLbl.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        titleLbl.textColor = Theme.textPrimary

        let subLbl = UILabel(frame: CGRect(x: 0, y: 20, width: 180, height: 14))
        if let acc = AppStore.shared.activeAccount {
            subLbl.text = "\(acc.name) • \(acc.model)"
        } else {
            subLbl.text = "Toque em Contas"
        }
        subLbl.textAlignment = .center
        subLbl.font = UIFont.systemFont(ofSize: 11, weight: .regular)
        subLbl.textColor = Theme.textSecondary
        subLbl.lineBreakMode = .byTruncatingTail

        container.addSubview(titleLbl)
        container.addSubview(subLbl)
        navigationItem.titleView = container
    }

    private func setupViews() {
        // TableView
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = Theme.bgPrimary
        tableView.separatorStyle = .none
        tableView.keyboardDismissMode = .interactive
        tableView.dataSource = self
        tableView.delegate = self
        tableView.estimatedRowHeight = 80
        tableView.rowHeight = UITableView.automaticDimension
        tableView.contentInset = UIEdgeInsets(top: 12, left: 0, bottom: 12, right: 0)
        tableView.register(MessageCell.self, forCellReuseIdentifier: MessageCell.reuseId)
        view.addSubview(tableView)

        // Empty state
        emptyView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(emptyView)

        let badge = UILabel()
        badge.translatesAutoresizingMaskIntoConstraints = false
        badge.text = "A"
        badge.textAlignment = .center
        badge.font = UIFont.systemFont(ofSize: 28, weight: .bold)
        badge.textColor = Theme.accent
        badge.backgroundColor = Theme.bgCard
        badge.layer.cornerRadius = 16
        badge.layer.masksToBounds = true
        badge.layer.borderWidth = 1
        badge.layer.borderColor = Theme.border.cgColor
        emptyView.addSubview(badge)

        emptyTitleLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyTitleLabel.font = UIFont.systemFont(ofSize: 19, weight: .bold)
        emptyTitleLabel.textColor = Theme.textPrimary
        emptyTitleLabel.textAlignment = .center
        emptyView.addSubview(emptyTitleLabel)

        emptyDescLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyDescLabel.font = UIFont.systemFont(ofSize: 14, weight: .regular)
        emptyDescLabel.textColor = Theme.textSecondary
        emptyDescLabel.textAlignment = .center
        emptyDescLabel.numberOfLines = 0
        emptyView.addSubview(emptyDescLabel)

        emptyActionBtn.translatesAutoresizingMaskIntoConstraints = false
        emptyActionBtn.setTitle("Conectar minha conta", for: .normal)
        emptyActionBtn.setTitleColor(.white, for: .normal)
        emptyActionBtn.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        emptyActionBtn.backgroundColor = Theme.accent
        emptyActionBtn.layer.cornerRadius = 10
        emptyActionBtn.contentEdgeInsets = UIEdgeInsets(top: 10, left: 18, bottom: 10, right: 18)
        emptyActionBtn.addTarget(self, action: #selector(openAccounts), for: .touchUpInside)
        emptyView.addSubview(emptyActionBtn)

        // Attach preview bar
        attachBar.translatesAutoresizingMaskIntoConstraints = false
        attachBar.backgroundColor = Theme.bgElevated
        attachBar.clipsToBounds = true
        view.addSubview(attachBar)

        attachThumb.translatesAutoresizingMaskIntoConstraints = false
        attachThumb.contentMode = .scaleAspectFill
        attachThumb.clipsToBounds = true
        attachThumb.layer.cornerRadius = 6
        attachBar.addSubview(attachThumb)

        attachLabel.translatesAutoresizingMaskIntoConstraints = false
        attachLabel.text = "Imagem anexada"
        attachLabel.font = UIFont.systemFont(ofSize: 13)
        attachLabel.textColor = Theme.textSecondary
        attachBar.addSubview(attachLabel)

        attachRemoveBtn.translatesAutoresizingMaskIntoConstraints = false
        attachRemoveBtn.setTitle("Remover", for: .normal)
        attachRemoveBtn.setTitleColor(Theme.danger, for: .normal)
        attachRemoveBtn.titleLabel?.font = UIFont.systemFont(ofSize: 13, weight: .semibold)
        attachRemoveBtn.addTarget(self, action: #selector(removeAttachment), for: .touchUpInside)
        attachBar.addSubview(attachRemoveBtn)

        // Composer
        composerView.translatesAutoresizingMaskIntoConstraints = false
        composerView.backgroundColor = Theme.bgElevated
        view.addSubview(composerView)

        let topLine = UIView()
        topLine.translatesAutoresizingMaskIntoConstraints = false
        topLine.backgroundColor = Theme.border
        composerView.addSubview(topLine)

        attachBtn.translatesAutoresizingMaskIntoConstraints = false
        attachBtn.setTitle("+", for: .normal)
        attachBtn.setTitleColor(Theme.textPrimary, for: .normal)
        attachBtn.titleLabel?.font = UIFont.systemFont(ofSize: 22, weight: .medium)
        attachBtn.backgroundColor = Theme.bgCard
        attachBtn.layer.cornerRadius = 18
        attachBtn.layer.borderWidth = 1
        attachBtn.layer.borderColor = Theme.border.cgColor
        attachBtn.addTarget(self, action: #selector(pickImage), for: .touchUpInside)
        composerView.addSubview(attachBtn)

        inputTextView.translatesAutoresizingMaskIntoConstraints = false
        inputTextView.backgroundColor = Theme.bgInput
        inputTextView.textColor = Theme.textPrimary
        inputTextView.font = UIFont.systemFont(ofSize: 15)
        inputTextView.layer.cornerRadius = 18
        inputTextView.layer.borderWidth = 1
        inputTextView.layer.borderColor = Theme.border.cgColor
        inputTextView.textContainerInset = UIEdgeInsets(top: 8, left: 10, bottom: 8, right: 10)
        inputTextView.delegate = self
        composerView.addSubview(inputTextView)

        sendBtn.translatesAutoresizingMaskIntoConstraints = false
        sendBtn.setTitle("Enviar", for: .normal)
        sendBtn.setTitleColor(.white, for: .normal)
        sendBtn.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        sendBtn.backgroundColor = Theme.accent
        sendBtn.layer.cornerRadius = 18
        sendBtn.contentEdgeInsets = UIEdgeInsets(top: 0, left: 14, bottom: 0, right: 14)
        sendBtn.addTarget(self, action: #selector(sendMessage), for: .touchUpInside)
        composerView.addSubview(sendBtn)

        let safe = view.safeAreaLayoutGuide
        composerBottomConstraint = composerView.bottomAnchor.constraint(equalTo: safe.bottomAnchor)
        attachBarHeightConstraint = attachBar.heightAnchor.constraint(equalToConstant: 0)
        inputHeightConstraint = inputTextView.heightAnchor.constraint(equalToConstant: 36)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: safe.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: attachBar.topAnchor),

            emptyView.centerXAnchor.constraint(equalTo: tableView.centerXAnchor),
            emptyView.centerYAnchor.constraint(equalTo: tableView.centerYAnchor, constant: -20),
            emptyView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            emptyView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28),

            badge.topAnchor.constraint(equalTo: emptyView.topAnchor),
            badge.centerXAnchor.constraint(equalTo: emptyView.centerXAnchor),
            badge.widthAnchor.constraint(equalToConstant: 56),
            badge.heightAnchor.constraint(equalToConstant: 56),

            emptyTitleLabel.topAnchor.constraint(equalTo: badge.bottomAnchor, constant: 12),
            emptyTitleLabel.leadingAnchor.constraint(equalTo: emptyView.leadingAnchor),
            emptyTitleLabel.trailingAnchor.constraint(equalTo: emptyView.trailingAnchor),

            emptyDescLabel.topAnchor.constraint(equalTo: emptyTitleLabel.bottomAnchor, constant: 8),
            emptyDescLabel.leadingAnchor.constraint(equalTo: emptyView.leadingAnchor),
            emptyDescLabel.trailingAnchor.constraint(equalTo: emptyView.trailingAnchor),

            emptyActionBtn.topAnchor.constraint(equalTo: emptyDescLabel.bottomAnchor, constant: 16),
            emptyActionBtn.centerXAnchor.constraint(equalTo: emptyView.centerXAnchor),
            emptyActionBtn.bottomAnchor.constraint(equalTo: emptyView.bottomAnchor),

            attachBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            attachBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            attachBar.bottomAnchor.constraint(equalTo: composerView.topAnchor),
            attachBarHeightConstraint,

            attachThumb.leadingAnchor.constraint(equalTo: attachBar.leadingAnchor, constant: 12),
            attachThumb.centerYAnchor.constraint(equalTo: attachBar.centerYAnchor),
            attachThumb.widthAnchor.constraint(equalToConstant: 34),
            attachThumb.heightAnchor.constraint(equalToConstant: 34),

            attachLabel.leadingAnchor.constraint(equalTo: attachThumb.trailingAnchor, constant: 10),
            attachLabel.centerYAnchor.constraint(equalTo: attachBar.centerYAnchor),

            attachRemoveBtn.trailingAnchor.constraint(equalTo: attachBar.trailingAnchor, constant: -12),
            attachRemoveBtn.centerYAnchor.constraint(equalTo: attachBar.centerYAnchor),

            composerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            composerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            composerBottomConstraint,

            topLine.topAnchor.constraint(equalTo: composerView.topAnchor),
            topLine.leadingAnchor.constraint(equalTo: composerView.leadingAnchor),
            topLine.trailingAnchor.constraint(equalTo: composerView.trailingAnchor),
            topLine.heightAnchor.constraint(equalToConstant: 1),

            attachBtn.leadingAnchor.constraint(equalTo: composerView.leadingAnchor, constant: 10),
            attachBtn.bottomAnchor.constraint(equalTo: composerView.bottomAnchor, constant: -8),
            attachBtn.widthAnchor.constraint(equalToConstant: 36),
            attachBtn.heightAnchor.constraint(equalToConstant: 36),

            inputTextView.leadingAnchor.constraint(equalTo: attachBtn.trailingAnchor, constant: 8),
            inputTextView.topAnchor.constraint(equalTo: composerView.topAnchor, constant: 8),
            inputTextView.bottomAnchor.constraint(equalTo: composerView.bottomAnchor, constant: -8),
            inputHeightConstraint,

            sendBtn.leadingAnchor.constraint(equalTo: inputTextView.trailingAnchor, constant: 8),
            sendBtn.trailingAnchor.constraint(equalTo: composerView.trailingAnchor, constant: -10),
            sendBtn.bottomAnchor.constraint(equalTo: composerView.bottomAnchor, constant: -8),
            sendBtn.heightAnchor.constraint(equalToConstant: 36)
        ])
    }

    private func setupKeyboardObservers() {
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillChange(_:)), name: UIResponder.keyboardWillShowNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(keyboardWillChange(_:)), name: UIResponder.keyboardWillHideNotification, object: nil)
    }

    @objc private func keyboardWillChange(_ note: Notification) {
        guard let info = note.userInfo,
              let frame = (info[UIResponder.keyboardFrameEndUserInfoKey] as? NSValue)?.cgRectValue,
              let duration = info[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double else { return }

        let isShowing = (note.name == UIResponder.keyboardWillShowNotification)
        let bottomInset = view.safeAreaInsets.bottom
        composerBottomConstraint.constant = isShowing ? -(frame.height - bottomInset) : 0

        UIView.animate(withDuration: duration) {
            self.view.layoutIfNeeded()
        }
        if isShowing {
            scrollToBottom()
        }
    }

    func refreshUI() {
        updateTitleView()
        let msgs = AppStore.shared.activeChat?.messages ?? []
        let hasMessages = !msgs.isEmpty || isSending
        emptyView.isHidden = hasMessages

        if let acc = AppStore.shared.activeAccount {
            emptyTitleLabel.text = "Pronto para conversar"
            emptyDescLabel.text = "Usando \(acc.name) (\(acc.model)).\nEnvie uma mensagem ou anexe uma foto."
            emptyActionBtn.isHidden = true
        } else {
            emptyTitleLabel.text = "Bem-vindo ao Antigravity"
            emptyDescLabel.text = "Conecte sua conta do Google Gemini (grátis), OpenRouter, Groq ou OpenAI para começar."
            emptyActionBtn.isHidden = false
        }

        tableView.reloadData()
        if hasMessages {
            scrollToBottom()
        }
    }

    private func scrollToBottom() {
        let count = tableView.numberOfRows(inSection: 0)
        if count > 0 {
            let ip = IndexPath(row: count - 1, section: 0)
            tableView.scrollToRow(at: ip, at: .bottom, animated: true)
        }
    }

    @objc private func openChats() {
        view.endEditing(true)
        let vc = ChatsListViewController()
        vc.onSelectChat = { [weak self] in
            self?.refreshUI()
        }
        let nav = DarkNavigationController(rootViewController: vc)
        present(nav, animated: true, completion: nil)
    }

    @objc private func openAccounts() {
        view.endEditing(true)
        let vc = AccountsViewController()
        vc.onUpdate = { [weak self] in
            self?.refreshUI()
        }
        let nav = DarkNavigationController(rootViewController: vc)
        present(nav, animated: true, completion: nil)
    }

    @objc private func startNewChat() {
        _ = AppStore.shared.createNewChat()
        refreshUI()
    }

    @objc private func pickImage() {
        let sheet = UIAlertController(title: "Enviar imagem", message: nil, preferredStyle: .actionSheet)
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            sheet.addAction(UIAlertAction(title: "Câmera", style: .default) { [weak self] _ in
                self?.presentImagePicker(source: .camera)
            })
        }
        sheet.addAction(UIAlertAction(title: "Galeria de Fotos", style: .default) { [weak self] _ in
            self?.presentImagePicker(source: .photoLibrary)
        })
        sheet.addAction(UIAlertAction(title: "Cancelar", style: .cancel, handler: nil))
        present(sheet, animated: true, completion: nil)
    }

    private func presentImagePicker(source: UIImagePickerController.SourceType) {
        let picker = UIImagePickerController()
        picker.sourceType = source
        picker.delegate = self
        present(picker, animated: true, completion: nil)
    }

    @objc private func removeAttachment() {
        pendingImageData = nil
        attachThumb.image = nil
        attachBarHeightConstraint.constant = 0
        UIView.animate(withDuration: 0.2) {
            self.view.layoutIfNeeded()
        }
    }

    @objc private func sendMessage() {
        guard !isSending else { return }
        let text = inputTextView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty || pendingImageData != nil else { return }

        guard let account = AppStore.shared.activeAccount else {
            openAccounts()
            return
        }

        let chatIdx = AppStore.shared.ensureActiveChat()
        var savedFileName: String? = nil
        if let imgData = pendingImageData {
            savedFileName = AppStore.shared.saveImageData(imgData)
        }

        let userMsg = ChatMessage(
            role: "user",
            text: text.isEmpty ? "Analise esta imagem." : text,
            imageFileName: savedFileName
        )

        AppStore.shared.chats[chatIdx].messages.append(userMsg)
        AppStore.shared.chats[chatIdx].updatedAt = Date()
        if AppStore.shared.chats[chatIdx].messages.count == 1 {
            AppStore.shared.chats[chatIdx].title = String(userMsg.text.prefix(34))
        }
        AppStore.shared.save()

        inputTextView.text = ""
        inputHeightConstraint.constant = 36
        removeAttachment()

        isSending = true
        sendBtn.isEnabled = false
        sendBtn.alpha = 0.5
        refreshUI()

        let messagesToSend = AppStore.shared.chats[chatIdx].messages
        let targetChatId = AppStore.shared.chats[chatIdx].id

        AIClient.shared.send(account: account, messages: messagesToSend) { [weak self] result in
            guard let self = self else { return }
            self.isSending = false
            self.sendBtn.isEnabled = true
            self.sendBtn.alpha = 1.0

            if let idx = AppStore.shared.chats.firstIndex(where: { $0.id == targetChatId }) {
                switch result {
                case .success(let reply):
                    AppStore.shared.chats[idx].messages.append(ChatMessage(role: "assistant", text: reply))
                case .failure(let err):
                    AppStore.shared.chats[idx].messages.append(ChatMessage(role: "assistant", text: "Erro: \(err.localizedDescription)", isError: true))
                }
                AppStore.shared.chats[idx].updatedAt = Date()
                AppStore.shared.save()
            }
            self.refreshUI()
        }
    }
}

extension ChatViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        let size = textView.sizeThatFits(CGSize(width: textView.bounds.width, height: CGFloat.greatestFiniteMagnitude))
        let clamped = min(max(36, size.height), 110)
        inputHeightConstraint.constant = clamped
    }
}

extension ChatViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        picker.dismiss(animated: true, completion: nil)
        guard let img = info[.originalImage] as? UIImage,
              let data = Theme.resizeImageForAPI(img) else { return }
        pendingImageData = data
        attachThumb.image = UIImage(data: data)
        attachBarHeightConstraint.constant = 48
        UIView.animate(withDuration: 0.2) {
            self.view.layoutIfNeeded()
        }
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true, completion: nil)
    }
}

extension ChatViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        let base = AppStore.shared.activeChat?.messages.count ?? 0
        return base + (isSending ? 1 : 0)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: MessageCell.reuseId, for: indexPath) as! MessageCell
        let msgs = AppStore.shared.activeChat?.messages ?? []
        if indexPath.row < msgs.count {
            let msg = msgs[indexPath.row]
            cell.configure(with: msg)
            cell.onLongPress = { [weak self] textToCopy in
                let sheet = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
                sheet.addAction(UIAlertAction(title: "Copiar texto", style: .default) { _ in
                    UIPasteboard.general.string = textToCopy
                })
                sheet.addAction(UIAlertAction(title: "Cancelar", style: .cancel, handler: nil))
                self?.present(sheet, animated: true, completion: nil)
            }
        } else {
            cell.configureTyping()
        }
        return cell
    }
}

final class MessageCell: UITableViewCell {
    static let reuseId = "MessageCell"

    private let bubbleView = UIView()
    private let msgImageView = UIImageView()
    private let msgLabel = UILabel()
    private var leadingConstraint: NSLayoutConstraint!
    private var trailingConstraint: NSLayoutConstraint!
    private var imageHeightConstraint: NSLayoutConstraint!
    private var rawText: String = ""

    var onLongPress: ((String) -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .clear
        selectionStyle = .none

        bubbleView.translatesAutoresizingMaskIntoConstraints = false
        bubbleView.layer.cornerRadius = 14
        bubbleView.layer.masksToBounds = true
        contentView.addSubview(bubbleView)

        msgImageView.translatesAutoresizingMaskIntoConstraints = false
        msgImageView.contentMode = .scaleAspectFill
        msgImageView.clipsToBounds = true
        msgImageView.layer.cornerRadius = 8
        bubbleView.addSubview(msgImageView)

        msgLabel.translatesAutoresizingMaskIntoConstraints = false
        msgLabel.numberOfLines = 0
        bubbleView.addSubview(msgLabel)

        leadingConstraint = bubbleView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12)
        trailingConstraint = bubbleView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12)
        imageHeightConstraint = msgImageView.heightAnchor.constraint(equalToConstant: 0)

        NSLayoutConstraint.activate([
            bubbleView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 4),
            bubbleView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
            bubbleView.widthAnchor.constraint(lessThanOrEqualTo: contentView.widthAnchor, multiplier: 0.85),

            msgImageView.topAnchor.constraint(equalTo: bubbleView.topAnchor, constant: 8),
            msgImageView.leadingAnchor.constraint(equalTo: bubbleView.leadingAnchor, constant: 8),
            msgImageView.trailingAnchor.constraint(equalTo: bubbleView.trailingAnchor, constant: -8),
            imageHeightConstraint,

            msgLabel.topAnchor.constraint(equalTo: msgImageView.bottomAnchor, constant: 6),
            msgLabel.leadingAnchor.constraint(equalTo: bubbleView.leadingAnchor, constant: 12),
            msgLabel.trailingAnchor.constraint(equalTo: bubbleView.trailingAnchor, constant: -12),
            msgLabel.bottomAnchor.constraint(equalTo: bubbleView.bottomAnchor, constant: -10)
        ])

        let lp = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
        bubbleView.addGestureRecognizer(lp)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc private func handleLongPress(_ g: UILongPressGestureRecognizer) {
        if g.state == .began && !rawText.isEmpty {
            onLongPress?(rawText)
        }
    }

    func configure(with msg: ChatMessage) {
        rawText = msg.text
        let isUser = (msg.role == "user")

        leadingConstraint.isActive = !isUser
        trailingConstraint.isActive = isUser

        if msg.isError {
            bubbleView.backgroundColor = Theme.errorBg
            bubbleView.layer.borderWidth = 1
            bubbleView.layer.borderColor = Theme.errorBorder.cgColor
            msgLabel.attributedText = Theme.formatMarkdown(msg.text, textColor: UIColor(red: 1, green: 0.72, blue: 0.75, alpha: 1))
        } else if isUser {
            bubbleView.backgroundColor = Theme.userBubble
            bubbleView.layer.borderWidth = 0
            msgLabel.attributedText = Theme.formatMarkdown(msg.text, textColor: .white)
        } else {
            bubbleView.backgroundColor = Theme.bgCard
            bubbleView.layer.borderWidth = 1
            bubbleView.layer.borderColor = Theme.border.cgColor
            msgLabel.attributedText = Theme.formatMarkdown(msg.text, textColor: Theme.textPrimary)
        }

        if let imgFile = msg.imageFileName, let data = AppStore.shared.loadImageData(fileName: imgFile), let img = UIImage(data: data) {
            msgImageView.image = img
            imageHeightConstraint.constant = 160
        } else {
            msgImageView.image = nil
            imageHeightConstraint.constant = 0
        }
    }

    func configureTyping() {
        rawText = ""
        leadingConstraint.isActive = true
        trailingConstraint.isActive = false
        bubbleView.backgroundColor = Theme.bgCard
        bubbleView.layer.borderWidth = 1
        bubbleView.layer.borderColor = Theme.border.cgColor
        msgImageView.image = nil
        imageHeightConstraint.constant = 0
        msgLabel.attributedText = NSAttributedString(string: "Pensando...", attributes: [
            .font: UIFont.italicSystemFont(ofSize: 14),
            .foregroundColor: Theme.textSecondary
        ])
    }
}
