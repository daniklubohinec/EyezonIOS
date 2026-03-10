//
// Created by Pavel Kuhayeu on 9/24/19.
// Copyright (c) 2019 Eyezon. All rights reserved.
//

import UIKit
import RxSwift
import RxCocoa
import RxDataSources

final class RxTableViewSectionedReloadDataSourceWithReloadSignal<S: AnimatableSectionModelType>: RxTableViewSectionedAnimatedDataSource<S> {
    
    private let relay = PublishRelay<Void>()
    
    var dataReloaded: Signal<Void> {
        return relay.asSignal()
    }
    
    override func tableView(_ tableView: UITableView, observedEvent: Event<[S]>) {
        super.tableView(tableView, observedEvent: observedEvent)
        relay.accept(())
    }
}
