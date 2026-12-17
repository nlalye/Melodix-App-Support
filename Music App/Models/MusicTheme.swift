//
//  MusicTheme.swift
//  Music App
//
//  Created by Nysa Lalye on 10/4/25.
//

import Foundation
import UIKit
import SwiftUI

struct MusicTheme{
    struct Fonts {
        static let body = UIFont(name: "Futura-Medium", size: 20) ?? UIFont.systemFont(ofSize: 18, weight: .medium)
    }
}

struct ThemeManager {
    
    func getFontFor() -> UIFont {
        return MusicTheme.Fonts.body
    }
    
}
