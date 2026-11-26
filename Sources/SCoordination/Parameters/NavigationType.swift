//
//  NavigationType.swift
//  BNCoordination
//
//  Created by Ляпин Михаил on 30.04.2024.
//

import UIKit

public enum NavigationType {
    case modal(UIViewController, presentationStyle: UIModalPresentationStyle, transitioningDelegate: UIViewControllerTransitioningDelegate?, completion: (() -> Void)?)
    case push(UIViewController)
    case set([UIViewController])
}
