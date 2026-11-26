//
//  UINavigationController+Retaining.swift
//  SCoordination
//
//  Created by Михаил Ляпин on 26.11.2026.
//

import UIKit
import ObjectiveC

private var retainedPayloadStoreKey: UInt8 = 0

public extension UINavigationController {

    /// Retains given payloads for as long as `viewController` remains in the
    /// navigation stack of this navigation controller.
    ///
    /// Retained payloads are released when the view controller leaves the
    /// stack, when `releaseRetainedPayloads(for:)` is called for it, or when
    /// this navigation controller is deallocated — whichever happens first.
    /// Payloads retained for the same view controller accumulate.
    ///
    /// Any other strong reference to a payload naturally extends its lifetime
    /// past its screen, e.g. while background work that captured the payload
    /// is still running.
    func retain(_ payloads: [AnyObject], for viewController: UIViewController) {
        guard !payloads.isEmpty else { return }
        retainedPayloadStore.retain(payloads, for: viewController)
    }

    /// Releases every payload retained for `viewController`.
    func releaseRetainedPayloads(for viewController: UIViewController) {
        retainedPayloadStoreIfPresent?.releasePayloads(for: viewController)
    }
}

extension UINavigationController {

    var retainedPayloadStoreIfPresent: RetainedPayloadStore? {
        objc_getAssociatedObject(
            self,
            &retainedPayloadStoreKey
        ) as? RetainedPayloadStore
    }

    private var retainedPayloadStore: RetainedPayloadStore {
        if let store = retainedPayloadStoreIfPresent {
            return store
        }
        let store = RetainedPayloadStore()
        objc_setAssociatedObject(
            self,
            &retainedPayloadStoreKey,
            store,
            .OBJC_ASSOCIATION_RETAIN_NONATOMIC
        )
        return store
    }

    /// Releases payloads of every view controller that already left the
    /// navigation stack. Called from `NavBarHandlingNavigationDelegate` on
    /// `didShow`, so that payloads removed by a pop are released only after
    /// the transition has finished.
    func sweepRetainedPayloads() {
        retainedPayloadStoreIfPresent?.releasePayloads(forViewControllersNotIn: viewControllers)
    }
}
