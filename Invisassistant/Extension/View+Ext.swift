//
//  View+Ext.swift
//  Invisassistant
//
//  Created by NY on 2026/6/27.
//

import SwiftUI

extension View {
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}
