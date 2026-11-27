//
//  BaseCoordinator.swift
//  BNCoordination
//
//  Created by Ляпин Михаил on 30.04.2024.
//

import UIKit
import os

open class NavigationCoordinator<DestinationType: Destination>: BaseCoordinator, @MainActor ExtendedNavigationHandling {
    
    public typealias RootViewController = UINavigationController
    
    // MARK: Public properties
    
    public private(set) var rootViewController: RootViewController
    
    // MARK: Private properties
    
    private var onStop: NavigationCompletion = .shouldClearViewHeirarchy
    private let navigationDelegate: UINavigationControllerDelegate
    
    /// The delegate that was installed on the root view controller before this
    /// coordinator took it over. Restored on deallocation, so that navigation
    /// bar management outlives coordinators that once replaced the installed
    /// delegate.
    private weak var previousNavigationDelegate: UINavigationControllerDelegate?
    private var didCallToStop: Bool = false
    
    // MARK: Init
    
    @MainActor
    public required override init(sharedDependencyContainer: ModuleDependencyContainer? = nil, with preconditionData: [String: Any] = [:]) {
        self.rootViewController = UINavigationController()
        let navigationDelegate = NavBarHandlingNavigationDelegate()
        self.navigationDelegate = navigationDelegate
        self.rootViewController.delegate = self.navigationDelegate
        super.init(sharedDependencyContainer: sharedDependencyContainer, with: preconditionData)
        navigationDelegate.onDidReachPlaceholderViewController = { [weak self] in
            guard let self else { return }
            self.shouldStop()
        }
    }
    
    @MainActor
    public init(
        rootViewController: UINavigationController? = nil,
        navigationDelegate: UINavigationControllerDelegate = NavBarHandlingNavigationDelegate(),
        sharedDependencyContainer: ModuleDependencyContainer? = nil,
        with preconditionData: [String: Any] = [:],
        onStop: NavigationCompletion = .doNothing
    ) {
        self.rootViewController = rootViewController ?? UINavigationController()
        self.previousNavigationDelegate = self.rootViewController.delegate
        self.navigationDelegate = navigationDelegate
        self.rootViewController.delegate = self.navigationDelegate
        self.onStop = onStop
        super.init(sharedDependencyContainer: sharedDependencyContainer, with: preconditionData)
        (navigationDelegate as? NavBarHandlingNavigationDelegate)?.onDidReachPlaceholderViewController = { [weak self] in
            guard let self else { return }
            self.shouldStop()
        }
    }
    
    deinit {
        if rootViewController.delegate !== previousNavigationDelegate {
            rootViewController.delegate = previousNavigationDelegate
        }
    }
    
    @MainActor
    public static func withContainerController(
        sharedDependencyContainer: ModuleDependencyContainer? = nil,
        with preconditionData: [String : Any] = [:],
        rootBackButtonParameters: BackButtonParameters = .systemDefault,
        onStop: NavigationCompletion = .shouldDismiss(animated: false)
    ) -> Self {
        let coordinator = Self(sharedDependencyContainer: sharedDependencyContainer, with: preconditionData)
        coordinator.onStop = onStop
        let placeholderViewController = PlaceholderViewController(rootBackButtonParameters: rootBackButtonParameters)
        coordinator.rootViewController.setViewControllers([placeholderViewController], animated: false)
        coordinator.rootViewController.modalPresentationStyle = .overFullScreen
        return coordinator
    }
    
    // MARK: Open methods
    
    open override func start() {
        navigateTo(.initial)
    }
    
    @MainActor
    open func prepareNavigationTransition(for destination: DestinationType) -> NavigationTransition? {
        fatalError("Please implement \(#function) method for setting up navigation from NavigationCoordinator.")
    }
    
    // MARK: Public methods
    
    public override func stop() {
        switch onStop {
        case .shouldClearViewHeirarchy:
            rootViewController.viewControllers.removeAll()
            // An empty stack makes the sweep release payloads of the whole cleared hierarchy.
            rootViewController.sweepRetainedPayloads()
        case .shouldPopLastViewController(let animated):
            rootViewController.presentedViewController?.dismiss(animated: animated)
            rootViewController.popViewController(animated: animated)
        case .shouldDismiss(let animated, let completion):
            guard let presenter = rootViewController.presentingViewController else {
                assertionFailure("Expected presented UINavigationController")
                break
            }
            presenter.dismiss(animated: animated, completion: completion)
        case .doNothing:
            break
        }
        super.stop()
    }
    
    public final func shouldStop() {
        guard !didCallToStop else {
            let logger = os.Logger()
            logger.warning("Has already called to stop this NavigationCoordinator, will ignore this call: \(String(describing: self))")
            return
        }
        didCallToStop = true
        willStop()
        stop()
        didStop()
    }
    
    /// A template method for a hook, that will happen right **before** `stop()` gets called
    open func willStop() {}
    
    /// A template method for a hook, that will happen right **after** `stop()` gets called
    open func didStop() {}
    
}

// MARK: Router

extension NavigationCoordinator where NavigationCoordinator: ReferenceCounting {
    public var unownedRouter: UnownedRouter<DestinationType> {
        UnownedRouter(self) { $0.strongRouter }
    }    
}
