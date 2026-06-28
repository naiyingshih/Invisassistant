//
//  PrimaryButton.swift
//  Invisassistant
//
//  Created by NY on 2026/6/27.
//

import SwiftUI

// Reusable Styles for the specific look
struct PrimaryButtonStyle: ButtonStyle {
    var isActive: Bool = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding()
            .frame(maxWidth: .infinity)
            .background(isActive ? Color.button : Color.gray.opacity(0.2))
            .foregroundColor(isActive ? .main : .gray)
            .cornerRadius(25)
            .opacity(configuration.isPressed ? 0.8 : 1.0)
    }
}
