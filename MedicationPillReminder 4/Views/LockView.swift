import SwiftUI

struct LockView: View {
    @EnvironmentObject private var auth: AuthenticationViewModel
    @State private var newCode = ""

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "pills.fill").font(.system(size: 54)).foregroundStyle(.teal)
            Text("Pill Reminder").font(.largeTitle.bold())
            Text("Sign in to manage your medication schedule")
                .foregroundStyle(.secondary).multilineTextAlignment(.center)

            Picker("Account", selection: $auth.isCreatingAccount) {
                Text("Sign In").tag(false)
                Text("Create Account").tag(true)
            }.pickerStyle(.segmented).padding(.horizontal, 28)

            TextField("Email address", text: $auth.email)
                .textInputAutocapitalization(.never).keyboardType(.emailAddress)
                .autocorrectionDisabled().textFieldStyle(.roundedBorder).padding(.horizontal, 28)
            SecureField("Password (at least 8 characters)", text: $auth.password)
                .textFieldStyle(.roundedBorder).padding(.horizontal, 28)

            if auth.isCreatingAccount {
                SecureField("Confirm password", text: $auth.confirmPassword)
                    .textFieldStyle(.roundedBorder).padding(.horizontal, 28)
                Button("Create Account") { auth.createAccount() }
                    .buttonStyle(.borderedProminent).tint(.teal).frame(maxWidth: .infinity)
            } else {
                Button("Sign In") { auth.signIn() }
                    .buttonStyle(.borderedProminent).tint(.teal).frame(maxWidth: .infinity)
            }

            if auth.hasFallbackCode {
                Divider().padding(.horizontal, 32)
                SecureField("Enter local passcode", text: $auth.enteredCode)
                    .keyboardType(.numberPad).textFieldStyle(.roundedBorder).padding(.horizontal, 28)
                Button("Unlock with Passcode") { auth.unlockWithCode() }.buttonStyle(.bordered)
            }
            Button { auth.authenticate() } label: { Label("Use Face ID / Touch ID", systemImage: "faceid") }
                .buttonStyle(.bordered)
            if let error = auth.errorMessage {
                Text(error).font(.footnote).foregroundStyle(.red).multilineTextAlignment(.center).padding(.horizontal)
            }
        }
        .padding()
        .alert(auth.alertTitle, isPresented: $auth.showAlert) {
            Button("OK") { auth.dismissAuthAlert() }
        } message: { Text(auth.alertMessage) }
    }
}
