//
//  Item.swift
//  TradeBook-ios
//
//  Created by Stepan Bezhuk on 07.12.2026.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
