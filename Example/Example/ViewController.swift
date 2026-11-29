import UIKit
import Combine
import DreamsEnterpriseSDK

//
// This ViewController is initialized and presented by InterfaceBuilder (Main.storyboard)
//
class ViewController: UIViewController {
    @IBAction func presentDreams() {
        let session = DreamsSDK.session(
            credentials: DreamsCredentials(idToken: "idToken"),
            locale: Locale(identifier: "en")
        )
        let container = DreamsSessionContainerViewController(session: session)
        container.modalPresentationStyle = .fullScreen
        present(container, animated: true)
    }

    @IBAction func presentDreamsWithLocation() {
        let viewController = DreamsViewController()
        let userCredentials = DreamsCredentials(idToken: "idToken")
        viewController.use(delegate: self)
        viewController.modalPresentationStyle = .fullScreen
        present(viewController, animated: true) {
            viewController.launch(with: userCredentials, locale: Locale(identifier: "en"), location: "/example/location") { result in
                switch result {
                case .success:
                    () // Dreams did launch successfully
                case .failure(let launchError):
                    switch launchError {
                    case .alreadyLaunched:
                        () // You cannot launch Dreams when launching is in progess
                    case .invalidCredentials:
                        () // The provided credentials were invalid
                    case .httpErrorStatus(let httpStatus):
                        print(httpStatus) // The server returned a HTTP error status
                    case .requestFailure(let error):
                        print(error) // Other server errors (NSError instance)
                    }
                }
            }
        }
    }
}

//
// Example implementation of DreamsDelegate
//
extension ViewController: DreamsDelegate {
    func handleDreamsTransferConsentRequested(requestId: String, consentId: String, completion: @escaping (Result<DreamsEnterpriseSDK.TransferConsentSuccess, DreamsEnterpriseSDK.TransferConsentError>) -> Void) {
        
    }
    
    func handleDreamsAccountRequested(requestId: String, dream: [String : Any], completion: @escaping (Result<DreamsEnterpriseSDK.AccountRequestedSuccess, DreamsEnterpriseSDK.AccountRequestedError>) -> Void) {
        
    }
    
    func handleDreamsCredentialsExpired(completion: @escaping (DreamsCredentials) -> Void) {
        print("IdToken expired event received")
        
        completion(DreamsCredentials(idToken: "newtoken"))
    }
    
    func handleDreamsTelemetryEvent(name: String, payload: [String : Any]) {
        print("Telemetry event received: \(name) with payload: \(payload)")
    }
    
    func handleDreamsAccountProvisionInitiated(completion: @escaping () -> Void) {
        print("Account Provision Initiated event received")

        completion()
    }
    
    func handleExitRequest() {
        // For example:
        presentedViewController?.dismiss(animated: true, completion: nil)
        print("Exit requested event received")
    }
}

final class DreamsSessionContainerViewController: UIViewController {

    private let session: DreamsSession
    private let navigationBar = UINavigationBar()
    private let backButton = UIBarButtonItem()
    private var cancellables = Set<AnyCancellable>()
    private var eventsTask: Task<Void, Never>?

    init(session: DreamsSession) {
        self.session = session
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        eventsTask?.cancel()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setUpNavigationBar()
        embedDreams()
        observeNavigation()
        observeEvents()
    }

    @objc private func didTapBack() {
        session.back()
    }

    private func setUpNavigationBar() {
        backButton.style = .plain
        backButton.target = self
        backButton.action = #selector(didTapBack)

        let item = UINavigationItem()
        item.leftBarButtonItem = backButton
        navigationBar.items = [item]

        navigationBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(navigationBar)
        NSLayoutConstraint.activate([
            navigationBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            navigationBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            navigationBar.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    private func embedDreams() {
        let dreams = DreamsViewController(session: session)
        addChild(dreams)
        dreams.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(dreams.view)
        NSLayoutConstraint.activate([
            dreams.view.topAnchor.constraint(equalTo: navigationBar.bottomAnchor),
            dreams.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            dreams.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            dreams.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        dreams.didMove(toParent: self)
    }

    private func observeNavigation() {
        session.$navigation
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                self?.backButton.title = state.canGoBack ? "Back" : "Close"
            }
            .store(in: &cancellables)
    }

    private func observeEvents() {
        eventsTask = Task { [weak self] in
            guard let self else { return }
            for await event in self.session.events {
                switch event {
                case .ready:
                    break
                case .exitRequested:
                    await self.closeDreams()
                case .credentialsExpired(let requestId):
                    self.session.updateCredentials(
                        requestId: requestId,
                        credentials: DreamsCredentials(idToken: "newtoken")
                    )
                case .telemetry(let name, let payload):
                    print("Telemetry event received: \(name) with payload: \(payload)")
                case .accountProvisionInitiated(let requestId):
                    self.session.accountProvisionInitiated(requestId: requestId)
                case .transferConsentRequested(let requestId, let consentId):
                    self.session.transferConsentSucceeded(
                        requestId: requestId,
                        consentId: consentId,
                        consentRef: "consentRef"
                    )
                case .accountRequested(let requestId, _):
                    self.session.accountRequestedSucceeded(requestId: requestId)
                }
            }
        }
    }

    @MainActor
    private func closeDreams() {
        session.end()
        dismiss(animated: true)
    }
}
