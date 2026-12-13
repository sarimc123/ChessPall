//
//  Item.swift
//  ChessPall
//
//  Created by Sarim Chaudhary on 12/13/26.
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
