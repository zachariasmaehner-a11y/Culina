//
//  ButtonStyles.swift
//  Week Peak
//
//  Created by Zacharias Mähner on 27.04.25.
//
import SwiftUI

struct PrimaryActionStyle: ButtonStyle {
    let color: Color
    let foreground: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .padding()
            .frame(maxWidth: .infinity)
            .background(color)
            .foregroundColor(foreground)
            .cornerRadius(12)
            .opacity(configuration.isPressed ? 0.7 : 1.0)
    }
}
