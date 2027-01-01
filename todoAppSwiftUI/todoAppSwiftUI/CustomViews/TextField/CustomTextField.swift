//
//  CustomTextField.swift
//  todoApp
//
//  Created by Kerem Saltık on 17.09.2025.
//

import SwiftUI
struct CustomTextField: View {
    var placeholder: String
    @Binding var text: String
    var isSecure: Bool = false
    
    private var prompt: Text {
        Text(placeholder).foregroundStyle(Color(.placeholderText))
    }
    
    var body: some View {
        Group{
            if isSecure{
                SecureField(placeholder, text: $text, prompt: prompt)
            }else{
                TextField(placeholder, text: $text, prompt: prompt)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 45)
        .foregroundStyle(.primary)
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(.systemGray4), lineWidth: 1))
        .background(Color(.systemBackground))
        .keyboardType(.emailAddress)
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
    }
}
