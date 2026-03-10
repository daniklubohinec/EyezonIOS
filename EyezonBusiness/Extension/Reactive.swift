//
//  Reactive.swift
//  Eyezon
//
//  Created by  MoreBlood on 26.05.2018.
//  Copyright © 2018 Report Team. All rights reserved.
//

import Foundation
import RxCocoa
import RxSwift

extension ControlPropertyType where Self.Element == String? {
    public var trimmed: ControlProperty<String> {
        let original: ControlProperty<String?> = self.asControlProperty()
        let values: Observable<String> = original.map { ($0 ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
        let valueSink: AnyObserver<String> = original.mapObserver { $0 }
        
        return ControlProperty<String>(values: values, valueSink: valueSink)
    }
}

extension Reactive where Base: UIControl {
    public var isEnabledOpacity: Binder<Bool> {
        return Binder(self.base) { control, value in
            control.isEnabled = value
            control.alpha = value ? 1 : 0.5
            control.backgroundColor = value ? R.color.cFF2D55() : UIColor.white.withAlphaComponent(0.4)
        }
    }
}
