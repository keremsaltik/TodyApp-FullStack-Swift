//
//  LoginViewModel.swift
//  todoAppSwiftUI
//
//  Created by Kerem Saltık on 12.03.2026.
//

import Foundation
internal import Combine


@MainActor
class LoginViewModel: ObservableObject {
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let userService = UserService.shared
    

    
    func login(mail: String, password: String){
        guard !mail.isEmpty, !password.isEmpty else{
            self.errorMessage = "Please fill all fields."
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        Task{
            do{
                try await userService.login(mail: mail, pass: password)
                
                isLoading = false
            }catch{
                isLoading = false
                self.errorMessage = message(for: error)
                print("Login hatası: \(error)")
            }
        }
    }
    
    private func message(for error: Error) -> String {
        switch error {
        case APIError.unauthorized:
            return "Incorrect email or password."
        case let error as URLError where error.code != .badServerResponse:
            return "Can't reach the server. Check your connection and try again."
        default:
            return "Something went wrong. Please try again."
        }
    }
}
