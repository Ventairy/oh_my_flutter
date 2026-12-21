import UIKit

final class SmsPresenterSpy: UIViewController {
  private(set) var presentations = 0

  override func present(_ controller: UIViewController, animated: Bool, completion: (() -> Void)? = nil) {
    presentations += 1
    completion?()
  }
}
