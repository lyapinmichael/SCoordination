//
//  BarsHandlingNavigationDelegate.swift
//  SCoordination
//
//  Created by Михаил Ляпин on 01.05.2026.
//

import UIKit

/// A base `UINavigationControllerDelegate` that hides the navigation bar for
/// view controllers that opt in via `shouldHideNavigationBar`, reports
/// reaching of a root `PlaceholderViewController`, and releases payloads
/// retained for view controllers that left the navigation stack.
///
/// - Note: payload release on `didShow` requires this class or a subclass to
/// stay installed as the delegate; with any other delegate, retained payloads
/// are released only when the navigation controller is deallocated.
open class NavBarHandlingNavigationDelegate: NSObject, UINavigationControllerDelegate{
    
    var onDidReachPlaceholderViewController: (() -> Void)?
    
    open func navigationController(
            _ navigationController: UINavigationController,
            willShow viewController: UIViewController,
            animated: Bool
        ) {
            let prefersHidden = viewController.shouldHideNavigationBar
            navigationController.setNavigationBarHidden(prefersHidden, animated: animated)
        }
    
    open func navigationController(_ navigationController: UINavigationController, didShow viewController: UIViewController, animated: Bool) {
        navigationController.sweepRetainedPayloads()
        if navigationController.viewControllers.count == 1 &&
            viewController is PlaceholderViewController {
            onDidReachPlaceholderViewController?()
        }
    }
    
}
