//
//  NavigationDelegateRestorationTests.swift
//  SCoordination
//
//  Created by Михаил Ляпин on 27.11.2026.
//

import XCTest
import UIKit
@testable import SCoordination

private final class StubNavigationDelegate: NSObject, UINavigationControllerDelegate {}

private enum TestDestination: Destination {
    case initial
}

@MainActor
final class NavigationDelegateRestorationTests: XCTestCase {

    func testCoordinatorRestoresDelegateItTookOver() {
        let originalDelegate = StubNavigationDelegate()
        let navigationController = UINavigationController()
        navigationController.delegate = originalDelegate
        
        weak var weakCoordinator: NavigationCoordinator<TestDestination>?
        autoreleasepool {
            let coordinator = NavigationCoordinator<TestDestination>(
                rootViewController: navigationController
            )
            coordinator.referenceCounter++
            weakCoordinator = coordinator
            XCTAssertFalse(
                navigationController.delegate === originalDelegate,
                "coordinator must install its own delegate on init"
            )
            coordinator.referenceCounter--
        }
        
        XCTAssertNil(
            weakCoordinator,
            "coordinator must be deallocated after its reference count reached zero"
        )
        XCTAssertTrue(
            navigationController.delegate === originalDelegate,
            "delegate installed before the coordinator took over must be restored on deallocation"
        )
    }
    
    func testCoordinatorRestoresInitTimeDelegateWhenSubclassReplacedIt() {
        let originalDelegate = StubNavigationDelegate()
        let replacementDelegate = StubNavigationDelegate()
        let navigationController = UINavigationController()
        navigationController.delegate = originalDelegate
        
        weak var weakCoordinator: NavigationCoordinator<TestDestination>?
        autoreleasepool {
            let coordinator = NavigationCoordinator<TestDestination>(
                rootViewController: navigationController
            )
            coordinator.referenceCounter++
            navigationController.delegate = replacementDelegate
            weakCoordinator = coordinator
            coordinator.referenceCounter--
        }
        
        XCTAssertNil(
            weakCoordinator,
            "coordinator must be deallocated after its reference count reached zero"
        )
        XCTAssertTrue(
            navigationController.delegate === originalDelegate,
            "delegate captured at init must be restored even if the installed one was replaced later"
        )
    }

}
