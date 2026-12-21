import MessageUI
import UIKit

final class IOSSmsHandler: NSObject, SmsHostApi, MFMessageComposeViewControllerDelegate {
  private let presenter: () -> UIViewController?
  private let makeComposer: (String, String?, MFMessageComposeViewControllerDelegate) -> UIViewController?
  private var composer: UIViewController?

  init(
    presenter: @escaping () -> UIViewController?,
    makeComposer: @escaping (String, String?, MFMessageComposeViewControllerDelegate) -> UIViewController? = { recipient, message, delegate in
      guard MFMessageComposeViewController.canSendText() else { return nil }
      let composer = MFMessageComposeViewController()
      composer.recipients = [recipient]
      composer.body = message
      composer.messageComposeDelegate = delegate
      return composer
    }
  ) {
    self.presenter = presenter
    self.makeComposer = makeComposer
  }

  func openSms(recipient: String, message: String?, completion: @escaping (Result<Bool, Error>) -> Void) {
    guard composer == nil, let host = presenter(), host.viewIfLoaded?.window != nil,
          host.presentedViewController == nil, !host.isBeingDismissed,
          let draft = makeComposer(recipient, message, self) else {
      completion(.success(false))
      return
    }
    composer = draft
    draft.isModalInPresentation = true
    host.present(draft, animated: true) {
      completion(.success(true))
    }
  }

  func messageComposeViewController(_ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult) {
    dismissComposer()
  }

  func dismissComposer() {
    composer?.dismiss(animated: true) { [weak self] in
      self?.composer = nil
    }
  }
}
