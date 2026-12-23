import UIKit

final class ChatsListViewController: UITableViewController {

    var onSelectChat: (() -> Void)?

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Conversas"
        view.backgroundColor = Theme.bgPrimary
        tableView.backgroundColor = Theme.bgPrimary
        tableView.separatorColor = Theme.border

        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Fechar", style: .plain, target: self, action: #selector(closeSelf))
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "+ Nova", style: .done, target: self, action: #selector(newChat))
    }

    @objc private func closeSelf() {
        dismiss(animated: true, completion: nil)
    }

    @objc private func newChat() {
        _ = AppStore.shared.createNewChat()
        onSelectChat?()
        dismiss(animated: true, completion: nil)
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return AppStore.shared.chats.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "ChatCell") ?? UITableViewCell(style: .subtitle, reuseIdentifier: "ChatCell")
        let chat = AppStore.shared.chats[indexPath.row]
        let isActive = (chat.id == AppStore.shared.activeChatId)

        cell.backgroundColor = isActive ? Theme.bgCard : Theme.bgPrimary
        cell.textLabel?.text = chat.title
        cell.textLabel?.textColor = Theme.textPrimary
        cell.textLabel?.font = UIFont.systemFont(ofSize: 15, weight: isActive ? .bold : .regular)

        cell.detailTextLabel?.text = "\(chat.messages.count) mensagens"
        cell.detailTextLabel?.textColor = Theme.textSecondary
        cell.accessoryType = isActive ? .checkmark : .none
        cell.tintColor = Theme.accent
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let chat = AppStore.shared.chats[indexPath.row]
        AppStore.shared.activeChatId = chat.id
        AppStore.shared.save()
        onSelectChat?()
        dismiss(animated: true, completion: nil)
    }

    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let chat = AppStore.shared.chats[indexPath.row]
            AppStore.shared.deleteChat(id: chat.id)
            tableView.deleteRows(at: [indexPath], with: .automatic)
            onSelectChat?()
        }
    }
}
