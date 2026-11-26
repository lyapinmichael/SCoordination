//
//  RetainedPayloadStore.swift
//  SCoordination
//
//  Created by Михаил Ляпин on 26.11.2026.
//

import UIKit

/// Holds arbitrary payloads retained for a bounded lifetime: a payload stays
/// retained for as long as the view controller it was retained for remains in
/// the navigation stack of the owning navigation controller.
///
/// The store lives on its navigation controller and is deallocated with it,
/// so every retained payload is also bounded by the lifetime of the whole flow.
final class RetainedPayloadStore {

    private var payloadsByViewController: [UIViewController: [AnyObject]] = [:]

    var isEmpty: Bool {
        payloadsByViewController.isEmpty
    }

    func retain(_ payloads: [AnyObject], for viewController: UIViewController) {
        guard !payloads.isEmpty else { return }
        payloadsByViewController[viewController, default: []].append(contentsOf: payloads)
    }

    func releasePayloads(for viewController: UIViewController) {
        payloadsByViewController.removeValue(forKey: viewController)
    }

    /// Drops payloads of every view controller that is no longer part of the
    /// given navigation stack.
    func releasePayloads(forViewControllersNotIn stack: [UIViewController]) {
        guard !isEmpty else { return }
        payloadsByViewController = payloadsByViewController.filter { stack.contains($0.key) }
    }
}
