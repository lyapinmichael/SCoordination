//
//  RetainedPayloadsTests.swift
//  SCoordination
//
//  Created by Михаил Ляпин on 26.11.2026.
//

import XCTest
import UIKit
@testable import SCoordination

@MainActor
final class RetainedPayloadsTests: XCTestCase {

    private var window: UIWindow!
    private var navigationController: UINavigationController!
    private var navigationDelegate: PayloadObservingDelegate!
    private var foreignDelegate: ForeignDelegate?

    override func setUp() {
        super.setUp()
        navigationDelegate = PayloadObservingDelegate()
        navigationController = UINavigationController()
        navigationController.delegate = navigationDelegate
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
        window.rootViewController = navigationController
        window.makeKeyAndVisible()
    }

    private func drainMainRunLoop() {
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
    }

    override func tearDown() {
        window.rootViewController = nil
        window = nil
        navigationController = nil
        navigationDelegate = nil
        super.tearDown()
    }

    func testPushRetainsPayloadForLifetimeOfPushedViewController() {
        weak var weakPayload: NSObject?
        autoreleasepool {
            let payload = NSObject()
            NavigationTransition.push(UIViewController(), animated: false)
                .perform(on: navigationController)
            NavigationTransition
                .push(UIViewController(), retaining: [payload], animated: false)
                .perform(on: navigationController)
            weakPayload = payload
        }
        XCTAssertNotNil(weakPayload, "payload must stay retained while its view controller is in the stack")

        navigationController.popViewController(animated: false)
        drainMainRunLoop()
        XCTAssertNil(weakPayload, "payload must be released after its view controller was popped")
    }

    func testPayloadStaysRetainedDuringPopAndIsReleasedAtDidShow() {
        weak var weakPayload: NSObject?
        autoreleasepool {
            let payload = NSObject()
            NavigationTransition.push(UIViewController(), animated: false)
                .perform(on: navigationController)
            NavigationTransition
                .push(UIViewController(), retaining: [payload], animated: false)
                .perform(on: navigationController)
            weakPayload = payload
        }
        navigationDelegate.payloadIsAliveAtWillShow = { weakPayload != nil }
        navigationDelegate.payloadIsAliveAtDidShow = { weakPayload != nil }

        navigationController.popViewController(animated: false)
        drainMainRunLoop()

        XCTAssertTrue(
            navigationDelegate.payloadWasAliveAtWillShow,
            "payload must stay retained through willShow of the returning view controller"
        )
        XCTAssertFalse(
            navigationDelegate.payloadWasAliveAtDidShow,
            "payload must be released by didShow of the returning view controller"
        )
    }

    func testSetViewControllersScopesPayloadToFirstPassedViewController() {
        weak var weakPayload: NSObject?
        let first = UIViewController()
        let second = UIViewController()
        autoreleasepool {
            let payload = NSObject()
            NavigationTransition
                .setViewControllers([first, second], retaining: [payload], animated: false)
                .perform(on: navigationController)
            weakPayload = payload
        }
        XCTAssertNotNil(weakPayload)

        navigationController.popViewController(animated: false)
        drainMainRunLoop()
        XCTAssertNotNil(weakPayload, "payload is scoped to the first view controller, which is still in the stack")

        NavigationTransition
            .setViewControllers([UIViewController()], animated: false)
            .perform(on: navigationController)
        drainMainRunLoop()
        XCTAssertNil(weakPayload, "payload must be released once the first view controller left the stack")
    }

    func testSweepReleasesPayloadsOfViewControllersRemovedFromStack() {
        weak var weakPayload: NSObject?
        autoreleasepool {
            let payload = NSObject()
            NavigationTransition.push(UIViewController(), animated: false)
                .perform(on: navigationController)
            NavigationTransition
                .push(UIViewController(), retaining: [payload], animated: false)
                .perform(on: navigationController)
            NavigationTransition.push(UIViewController(), animated: false)
                .perform(on: navigationController)
            weakPayload = payload
        }
        XCTAssertNotNil(weakPayload)

        navigationController.popToRootViewController(animated: false)
        drainMainRunLoop()
        XCTAssertNil(weakPayload, "pop to root must release payloads of removed view controllers")
    }

    func testPayloadsAreReleasedWhenPoppingToRootPlaceholder() {
        weak var weakPayload: NSObject?
        autoreleasepool {
            let payload = NSObject()
            NavigationTransition
                .setViewControllers([UIViewController()], retaining: [payload], canPopFromRoot: true)
                .perform(on: navigationController)
            weakPayload = payload
        }
        XCTAssertNotNil(weakPayload)

        navigationController.popViewController(animated: false)
        drainMainRunLoop()
        XCTAssertNil(weakPayload, "payload must be released when its view controller popped onto the root placeholder")
    }

    func testPayloadsAreReleasedWithNavigationControllerEvenWithForeignDelegate() {
        weak var weakPayload: NSObject?
        var localNavigation: UINavigationController?
        var localWindow: UIWindow?
        autoreleasepool {
            let payload = NSObject()
            let delegate = ForeignDelegate()
            let navigation = UINavigationController()
            navigation.delegate = delegate
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 320, height: 480))
            window.rootViewController = navigation
            window.makeKeyAndVisible()
            NavigationTransition
                .push(UIViewController(), retaining: [payload], animated: false)
                .perform(on: navigation)
            weakPayload = payload
            foreignDelegate = delegate
            localNavigation = navigation
            localWindow = window
        }
        localNavigation?.popViewController(animated: false)
        XCTAssertNotNil(
            weakPayload,
            "without the base delegate no per-pop sweep runs, so the payload is bounded only by the navigation controller"
        )

        foreignDelegate = nil
        localNavigation = nil
        localWindow = nil
        XCTAssertNil(weakPayload, "payload must be released when the navigation controller is deallocated")
    }

    func testRetainAndReleaseRetainedPayloads() {
        weak var weakPayload: NSObject?
        var viewController: UIViewController?
        autoreleasepool {
            let payload = NSObject()
            let retainedFor = UIViewController()
            navigationController.retain([payload], for: retainedFor)
            weakPayload = payload
            viewController = retainedFor
        }
        XCTAssertNotNil(weakPayload)

        navigationController.releaseRetainedPayloads(for: viewController!)
        XCTAssertNil(weakPayload)
        viewController = nil
    }

    func testRetainAccumulatesPayloadsForSameViewController() {
        weak var weakFirst: NSObject?
        weak var weakSecond: NSObject?
        var viewController: UIViewController?
        autoreleasepool {
            let first = NSObject()
            let second = NSObject()
            let retainedFor = UIViewController()
            navigationController.retain([first], for: retainedFor)
            navigationController.retain([second], for: retainedFor)
            weakFirst = first
            weakSecond = second
            viewController = retainedFor
        }
        XCTAssertNotNil(weakFirst)
        XCTAssertNotNil(weakSecond)

        navigationController.releaseRetainedPayloads(for: viewController!)
        XCTAssertNil(weakFirst)
        XCTAssertNil(weakSecond)
        viewController = nil
    }

    func testPushWithoutPayloadsDoesNotAllocateTheStore() {
        NavigationTransition.push(UIViewController(), animated: false)
            .perform(on: navigationController)
        navigationController.popViewController(animated: false)
        NavigationTransition.setViewControllers([UIViewController()], animated: false)
            .perform(on: navigationController)

        XCTAssertNil(
            navigationController.retainedPayloadStoreIfPresent,
            "transitions without payloads must not allocate the store"
        )
    }

    func testCoordinatorClearingHierarchyOnStopReleasesRetainedPayloads() {
        weak var weakPayload: NSObject?
        var coordinator: TestFlowCoordinator?
        autoreleasepool {
            let payload = NSObject()
            let flowCoordinator = TestFlowCoordinator()
            flowCoordinator.retainedPayload = payload
            flowCoordinator.start()
            flowCoordinator.retainedPayload = nil
            weakPayload = payload
            coordinator = flowCoordinator
        }
        XCTAssertNotNil(weakPayload)

        coordinator?.shouldStop()
        XCTAssertNil(weakPayload, "clearing the view hierarchy on stop must release retained payloads")
        coordinator = nil
    }
}

private final class PayloadObservingDelegate: NavBarHandlingNavigationDelegate {

    var payloadIsAliveAtWillShow: (() -> Bool)?
    var payloadIsAliveAtDidShow: (() -> Bool)?

    private(set) var payloadWasAliveAtWillShow = false
    private(set) var payloadWasAliveAtDidShow = false

    override func navigationController(
        _ navigationController: UINavigationController,
        willShow viewController: UIViewController,
        animated: Bool
    ) {
        super.navigationController(navigationController, willShow: viewController, animated: animated)
        payloadWasAliveAtWillShow = payloadIsAliveAtWillShow?() ?? payloadWasAliveAtWillShow
    }

    override func navigationController(
        _ navigationController: UINavigationController,
        didShow viewController: UIViewController,
        animated: Bool
    ) {
        super.navigationController(navigationController, didShow: viewController, animated: animated)
        payloadWasAliveAtDidShow = payloadIsAliveAtDidShow?() ?? payloadWasAliveAtDidShow
    }
}

private final class ForeignDelegate: NSObject, UINavigationControllerDelegate {}

private enum TestDestination: Destination {
    case first

    static var initial: TestDestination { .first }
}

private final class TestFlowCoordinator: NavigationCoordinator<TestDestination> {

    var retainedPayload: AnyObject?

    override func prepareNavigationTransition(for destination: TestDestination) -> NavigationTransition? {
        NavigationTransition.setViewControllers(
            [UIViewController()],
            retaining: retainedPayload.map { [$0] } ?? [],
            animated: false
        )
    }
}
